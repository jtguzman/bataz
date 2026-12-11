import { WebSocketServer, WebSocket } from "ws";
import { randomUUID } from "crypto";
import { readFileSync } from "fs";
import { GodotConnectionError, GodotCommandError, TimeoutError, } from "./utils/errors.js";
import { registerPort, unregisterPort } from "./utils/port-registry.js";
const BASE_PORT = 6505;
const MAX_PORT = 6509;
const COMMAND_TIMEOUT_MS = 30000;
const HEARTBEAT_INTERVAL_MS = 10000;
const HEARTBEAT_TIMEOUT_MS = HEARTBEAT_INTERVAL_MS * 3;
const TCP_KEEPALIVE_DELAY_MS = 5000;
// The editor retries a port every 3s (and reads the port registry every 1s),
// so a freshly bound server needs slightly longer than one retry interval
// before concluding nobody will dial in.
const REBIND_CLIENT_WAIT_MS = 4000;
// A single bind attempt must always settle; see bindWebSocketServer.
const BIND_TIMEOUT_MS = 3000;
/**
 * Parses one message from the editor plugin.
 *
 * Godot's JSON.stringify escapes only \b \f \n \r \t and leaves the other
 * control characters (ESC from ANSI colour codes, for example) raw inside
 * strings, which JSON.parse rejects (issue #51). Add-ons up to v1.20.2 send
 * such text as is, so a failed parse is retried once with every raw control
 * character escaped. The plugin sends compact JSON, which has no control
 * characters outside strings, so the repair never changes the meaning.
 * When even that fails, the request id is pulled out with a regex so the
 * caller can fail that one request at once instead of waiting for its timeout.
 */
export function parseGodotMessage(data) {
    try {
        return { ok: true, value: JSON.parse(data), repaired: false };
    }
    catch (first) {
        // Godot's String.json_escape() also writes a vertical tab as "\v", which
        // is not a JSON escape; an unescaped backslash + v becomes \u000b.
        const repairedText = data
            // eslint-disable-next-line no-control-regex
            .replace(/[\u0000-\u001f]/g, (c) => "\\u" + c.charCodeAt(0).toString(16).padStart(4, "0"))
            .replace(/(?<!\\)((?:\\\\)*)\\v/g, "$1\\u000b");
        if (repairedText !== data) {
            try {
                return { ok: true, value: JSON.parse(repairedText), repaired: true };
            }
            catch {
                // fall through to the id salvage below
            }
        }
        const idMatch = /"id"\s*:\s*"([^"\\]+)"/.exec(data);
        return {
            ok: false,
            reason: first instanceof Error ? first.message : String(first),
            id: idMatch ? idMatch[1] : undefined,
        };
    }
}
export class GodotConnection {
    wss = null;
    client = null;
    port;
    fixedPort;
    basePort;
    maxPort;
    pendingRequests = new Map();
    heartbeatTimer = null;
    lastPongAt = 0;
    connectPromise = null;
    clientWaitPromise = null;
    shutDown = false;
    bindFailure = null;
    connectWaitMs;
    /**
     * `connectWaitMs`: when a command arrives while the port is bound but the
     * editor has not dialled in yet (typically right after this server
     * started), wait up to this long for it before failing. 0 (the default)
     * fails at once, as before. Set from GODOT_MCP_CONNECT_WAIT_MS.
     */
    constructor(port = BASE_PORT, fixedPort = false, options = {}) {
        this.port = port;
        this.fixedPort = fixedPort;
        this.basePort = options.basePort ?? BASE_PORT;
        this.maxPort = options.maxPort ?? MAX_PORT;
        this.connectWaitMs = Math.max(0, options.connectWaitMs ?? 0);
    }
    /**
     * Start WebSocket server, retrying on the next port if the first bind races.
     * Safe to call repeatedly; concurrent calls share one in-flight attempt.
     */
    async connect() {
        if (this.shutDown)
            return;
        if (this.wss)
            return;
        if (this.connectPromise)
            return this.connectPromise;
        this.connectPromise = this.connectOnce().finally(() => {
            this.connectPromise = null;
        });
        return this.connectPromise;
    }
    async connectOnce() {
        if (this.wss)
            return;
        const candidates = this.fixedPort
            ? [this.port]
            : Array.from({ length: this.maxPort - this.basePort + 1 }, (_, i) => this.basePort + i);
        let lastError = null;
        for (const port of candidates) {
            try {
                const wss = await this.bindWebSocketServer(port);
                // disconnect() may have run while this bind was in flight. Assigning
                // this.wss now would resurrect a server nobody can shut down.
                if (this.shutDown) {
                    wss.close();
                    return;
                }
                this.wss = wss;
                this.port = port;
                this.attachConnectionHandler(wss);
                // Announce the port so the editor dials it right away and never has
                // to probe the empty ones (see utils/port-registry.ts).
                registerPort(port);
                console.error(`[MCP] WebSocket server listening on ws://127.0.0.1:${port}`);
                return;
            }
            catch (err) {
                lastError = err;
                // EADDRINUSE means another MCP server (likely a parallel Claude session)
                // won the bind race. Silently try the next port. Other errors are
                // logged so we don't swallow real config problems.
                if (err.code !== "EADDRINUSE") {
                    console.error(`[MCP] Bind failed on port ${port}: ${err.message}`);
                }
            }
        }
        const range = this.fixedPort
            ? String(this.port)
            : `${this.basePort}-${this.maxPort}`;
        // Only blame occupied ports when that is what actually happened; a
        // permission or configuration failure needs a different fix entirely.
        const lastCode = lastError?.code;
        let hint;
        if (this.fixedPort) {
            hint =
                "Try removing GODOT_MCP_PORT from your client config to enable auto-scanning, or kill the process holding the port.";
        }
        else if (lastCode === "EADDRINUSE" || lastCode === undefined) {
            hint =
                "All ports are occupied — likely too many parallel Claude Code sessions or stale node MCP processes.";
        }
        else {
            hint = `The last attempt failed with ${lastCode}, which is not a port collision — check permissions and any local firewall or network configuration.`;
        }
        const message = `Failed to bind WebSocket server on port range ${range}. ` +
            `Last error: ${lastError?.message ?? "unknown"}. ${hint}`;
        this.bindFailure = message;
        throw new GodotConnectionError(message);
    }
    /**
     * Called before giving up on a command. If this server never bound a port —
     * every slot was held at startup — retry the bind now, then give the editor
     * a moment to dial in (it rescans every 3s). Without this a single startup
     * bind failure kills the whole session even after the blocking process exits.
     */
    async ensureConnected() {
        if (this.isConnected())
            return;
        // A recovery started by another command has already bound the port and is
        // waiting for the editor to dial in. Join that wait instead of concluding
        // from a half-finished recovery that the editor is absent.
        if (this.clientWaitPromise) {
            await this.clientWaitPromise;
            return;
        }
        if (this.wss) {
            // Bound, but no editor attached. Optionally give it time to dial in.
            if (this.connectWaitMs > 0)
                await this.joinClientWait(this.connectWaitMs);
            return;
        }
        try {
            await this.connect();
            this.bindFailure = null;
        }
        catch {
            return; // bindFailure holds the reason; sendCommand reports it
        }
        // Another caller may have started its own wait while this one was inside
        // connect(). Join theirs rather than overwriting it — two pollers would
        // race, and the older finally() would clear the newer promise.
        if (this.clientWaitPromise) {
            await this.clientWaitPromise;
            return;
        }
        await this.joinClientWait(Math.max(REBIND_CLIENT_WAIT_MS, this.connectWaitMs));
    }
    /** Join the in-flight wait for the editor, or start one. */
    joinClientWait(timeoutMs) {
        if (this.clientWaitPromise)
            return this.clientWaitPromise;
        const wait = this.waitForClient(timeoutMs).finally(() => {
            if (this.clientWaitPromise === wait) {
                this.clientWaitPromise = null;
            }
        });
        this.clientWaitPromise = wait;
        return wait;
    }
    /**
     * Wait until the Godot editor is connected, binding the port first if
     * needed. Resolves true once connected, false when `timeoutMs` passes (or
     * the server shuts down) first. Used by the wait_for_editor tool.
     */
    async waitForEditor(timeoutMs) {
        const deadline = Date.now() + Math.max(0, timeoutMs);
        while (!this.isConnected() && !this.shutDown) {
            const remaining = deadline - Date.now();
            if (remaining <= 0)
                break;
            if (!this.wss) {
                try {
                    await this.connect();
                    this.bindFailure = null;
                }
                catch {
                    // Every port is taken; try again shortly until the deadline.
                    await new Promise((r) => setTimeout(r, Math.min(500, remaining)));
                    continue;
                }
            }
            await this.joinClientWait(Math.min(remaining, 1000));
        }
        return this.isConnected();
    }
    waitForClient(timeoutMs) {
        return new Promise((resolve) => {
            if (this.isConnected())
                return resolve();
            const started = Date.now();
            const poll = setInterval(() => {
                if (this.isConnected() || this.shutDown || Date.now() - started >= timeoutMs) {
                    clearInterval(poll);
                    resolve();
                }
            }, 200);
        });
    }
    /** Explains *why* there is no usable connection, without blaming the editor wrongly. */
    disconnectedReason() {
        if (this.wss === null) {
            const range = this.fixedPort
                ? String(this.port)
                : `${this.basePort}-${this.maxPort}`;
            return (`This MCP server could not bind a port in ${range} — every port is occupied, ` +
                `most likely by other MCP client sessions (live or stale). The Godot editor itself is probably fine. ` +
                `Close an unused session, or quit stale node processes holding those ports; this server retries the bind on every call.` +
                (this.bindFailure ? ` Details: ${this.bindFailure}` : ""));
        }
        return (`Godot editor is not connected on port ${this.port}. ` +
            `Make sure the Godot MCP Pro plugin is enabled and the editor is running. ` +
            `Right after this server starts the editor may need a few seconds to dial in: ` +
            `call wait_for_editor, or set GODOT_MCP_CONNECT_WAIT_MS to wait automatically.`);
    }
    /**
     * Try to bind a single WebSocketServer. Resolves once 'listening' fires,
     * rejects on bind error or if neither event arrives.
     *
     * The timeout matters: sendCommand now reaches connect() on every call, so a
     * socket that never fires either event would hang the tool call forever
     * rather than merely failing startup once.
     */
    bindWebSocketServer(port) {
        return new Promise((resolve, reject) => {
            const wss = new WebSocketServer({ port, host: "127.0.0.1" });
            const timer = setTimeout(() => {
                wss.off("listening", onListening);
                wss.off("error", onError);
                wss.close();
                reject(new Error(`Bind on port ${port} did not settle within ${BIND_TIMEOUT_MS}ms`));
            }, BIND_TIMEOUT_MS);
            const onError = (err) => {
                clearTimeout(timer);
                wss.off("listening", onListening);
                wss.close();
                reject(err);
            };
            const onListening = () => {
                clearTimeout(timer);
                wss.off("error", onError);
                // Re-attach a runtime error handler now that the server is live.
                // Pre-bind errors fail the connect attempt; post-bind errors are logged.
                wss.on("error", (err) => {
                    console.error("[MCP] WebSocket server error:", err.message);
                });
                resolve(wss);
            };
            wss.once("error", onError);
            wss.once("listening", onListening);
        });
    }
    attachConnectionHandler(wss) {
        wss.on("connection", (ws) => {
            console.error("[MCP] Godot editor connected");
            // Enable OS-level TCP keepalive so half-open sockets surface faster
            // than the Windows default (~2 hours). Application-level heartbeat
            // below is still the primary detection mechanism.
            const sock = ws._socket;
            sock?.setKeepAlive?.(true, TCP_KEEPALIVE_DELAY_MS);
            if (this.client) {
                this.client.close(1000, "Replaced by new connection");
            }
            this.client = ws;
            this.lastPongAt = Date.now();
            this.startHeartbeat();
            ws.on("message", (data) => {
                this.handleMessage(data.toString());
            });
            ws.on("close", () => {
                console.error("[MCP] Godot editor disconnected");
                if (this.client === ws) {
                    this.client = null;
                    this.stopHeartbeat();
                    this.rejectAllPending(new GodotConnectionError("Godot disconnected"));
                }
            });
            ws.on("error", (err) => {
                console.error("[MCP] WebSocket error:", err.message);
            });
        });
    }
    disconnect() {
        // Set before tearing anything down: a bind still in flight checks this and
        // closes its socket instead of installing it after shutdown. Without it,
        // sendCommand's lazy re-bind could also start a fresh server post-close.
        this.shutDown = true;
        this.stopHeartbeat();
        if (this.client) {
            this.client.close(1000, "Server shutting down");
            this.client = null;
        }
        if (this.wss) {
            unregisterPort(this.port);
            this.wss.close();
            this.wss = null;
        }
        this.rejectAllPending(new GodotConnectionError("Server shut down"));
    }
    isConnected() {
        return this.client?.readyState === WebSocket.OPEN;
    }
    getPort() {
        return this.port;
    }
    /**
     * `timeoutMs` overrides the default per-command deadline. Needed by commands
     * that legitimately run for minutes — a headless test suite, for instance —
     * which would otherwise be reported as failed while still running.
     */
    async sendCommand(method, params = {}, timeoutMs = COMMAND_TIMEOUT_MS) {
        if (!this.isConnected()) {
            await this.ensureConnected();
        }
        if (!this.isConnected()) {
            throw new GodotConnectionError(this.disconnectedReason());
        }
        const id = randomUUID();
        const request = {
            jsonrpc: "2.0",
            method,
            params,
            id,
        };
        // Serialize before registering the request, so a payload that cannot be
        // encoded fails immediately instead of leaving a pending entry and a live
        // timer behind to expire as a bogus timeout.
        let payload;
        try {
            payload = JSON.stringify(request);
        }
        catch (err) {
            throw new GodotConnectionError(`Could not serialize parameters for ${method}: ${err.message}`);
        }
        return new Promise((resolve, reject) => {
            const timer = setTimeout(() => {
                this.pendingRequests.delete(id);
                reject(new TimeoutError(method, timeoutMs));
            }, timeoutMs);
            const fail = (err) => {
                clearTimeout(timer);
                this.pendingRequests.delete(id);
                reject(err);
            };
            this.pendingRequests.set(id, {
                resolve: resolve,
                reject,
                timer,
            });
            // Report a send failure as such. Without the callback an async write
            // error is swallowed and the caller waits out the full timeout, which
            // reads as "Godot is slow" rather than "the message never left".
            this.client.send(payload, (err) => {
                if (err) {
                    fail(new GodotConnectionError(`Failed to send ${method} to Godot: ${err.message}`));
                }
            });
        });
    }
    /**
     * Token the editor may demand before accepting commands. Optional and off by
     * default: when the editor does not ask, none of this runs.
     */
    resolveAuthToken() {
        const inline = process.env.GODOT_MCP_TOKEN;
        if (inline && inline.trim())
            return inline.trim();
        const file = process.env.GODOT_MCP_TOKEN_FILE;
        if (file) {
            try {
                return readFileSync(file, "utf-8").trim();
            }
            catch (err) {
                console.error(`[MCP] Could not read GODOT_MCP_TOKEN_FILE: ${err.message}`);
            }
        }
        return null;
    }
    sendAuth(ws) {
        const token = this.resolveAuthToken();
        if (!token) {
            console.error("[MCP] The editor requires a connection token, but neither GODOT_MCP_TOKEN nor GODOT_MCP_TOKEN_FILE is set. " +
                "The token is in the project's user://mcp_auth_token — see SECURITY.md.");
            return;
        }
        ws.send(JSON.stringify({
            jsonrpc: "2.0",
            method: "auth",
            params: { token },
            id: randomUUID(),
        }));
    }
    handleMessage(data) {
        const parsed = parseGodotMessage(data);
        if (!parsed.ok) {
            console.error("[MCP] Failed to parse message from Godot:", data.slice(0, 500));
            // Dropping the message silently left the caller waiting for its whole
            // timeout (issue #51). When the id can still be read, fail that call now.
            if (parsed.id) {
                const pending = this.pendingRequests.get(parsed.id);
                if (pending) {
                    clearTimeout(pending.timer);
                    this.pendingRequests.delete(parsed.id);
                    pending.reject(new GodotCommandError(-32700, `The editor sent a response the server could not parse as JSON: ${parsed.reason}`, { preview: data.slice(0, 300) }));
                }
            }
            return;
        }
        const msg = parsed.value;
        // The editor asks for a token only when its owner opted in.
        if (msg.method === "auth_required") {
            if (this.client)
                this.sendAuth(this.client);
            return;
        }
        const method = msg.method;
        if (method === "pong") {
            this.lastPongAt = Date.now();
            return;
        }
        // Godot may also send unsolicited pings — reply so its inactivity timer resets
        if (method === "ping") {
            this.lastPongAt = Date.now();
            if (this.isConnected()) {
                this.client.send(JSON.stringify({ jsonrpc: "2.0", method: "pong", params: {} }));
            }
            return;
        }
        if (!msg.id)
            return;
        const pending = this.pendingRequests.get(msg.id);
        if (!pending)
            return;
        clearTimeout(pending.timer);
        this.pendingRequests.delete(msg.id);
        if (msg.error) {
            pending.reject(new GodotCommandError(msg.error.code, msg.error.message, msg.error.data));
        }
        else {
            pending.resolve(msg.result);
        }
    }
    rejectAllPending(error) {
        for (const [, pending] of this.pendingRequests) {
            clearTimeout(pending.timer);
            pending.reject(error);
        }
        this.pendingRequests.clear();
    }
    startHeartbeat() {
        this.stopHeartbeat();
        this.heartbeatTimer = setInterval(() => {
            if (!this.isConnected())
                return;
            // If Godot has been silent for too long, the socket is likely half-open.
            // terminate() forcibly destroys the TCP socket (vs close() which waits
            // for a FIN ack that will never arrive on a dead link).
            if (Date.now() - this.lastPongAt > HEARTBEAT_TIMEOUT_MS) {
                console.error(`[MCP] Heartbeat timeout (no pong for ${HEARTBEAT_TIMEOUT_MS}ms) — terminating dead connection`);
                const dead = this.client;
                this.client = null;
                this.stopHeartbeat();
                this.rejectAllPending(new GodotConnectionError("Heartbeat timeout — Godot connection lost"));
                dead?.terminate();
                return;
            }
            this.client.send(JSON.stringify({ jsonrpc: "2.0", method: "ping", params: {} }));
        }, HEARTBEAT_INTERVAL_MS);
    }
    stopHeartbeat() {
        if (this.heartbeatTimer) {
            clearInterval(this.heartbeatTimer);
            this.heartbeatTimer = null;
        }
    }
}
//# sourceMappingURL=godot-connection.js.map