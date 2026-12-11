export type ParsedGodotMessage = {
    ok: true;
    value: unknown;
    repaired: boolean;
} | {
    ok: false;
    reason: string;
    id?: string;
};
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
export declare function parseGodotMessage(data: string): ParsedGodotMessage;
export declare class GodotConnection {
    private wss;
    private client;
    private port;
    private fixedPort;
    private basePort;
    private maxPort;
    private pendingRequests;
    private heartbeatTimer;
    private lastPongAt;
    private connectPromise;
    private clientWaitPromise;
    private shutDown;
    private bindFailure;
    private connectWaitMs;
    /**
     * `connectWaitMs`: when a command arrives while the port is bound but the
     * editor has not dialled in yet (typically right after this server
     * started), wait up to this long for it before failing. 0 (the default)
     * fails at once, as before. Set from GODOT_MCP_CONNECT_WAIT_MS.
     */
    constructor(port?: number, fixedPort?: boolean, options?: {
        basePort?: number;
        maxPort?: number;
        connectWaitMs?: number;
    });
    /**
     * Start WebSocket server, retrying on the next port if the first bind races.
     * Safe to call repeatedly; concurrent calls share one in-flight attempt.
     */
    connect(): Promise<void>;
    private connectOnce;
    /**
     * Called before giving up on a command. If this server never bound a port —
     * every slot was held at startup — retry the bind now, then give the editor
     * a moment to dial in (it rescans every 3s). Without this a single startup
     * bind failure kills the whole session even after the blocking process exits.
     */
    private ensureConnected;
    /** Join the in-flight wait for the editor, or start one. */
    private joinClientWait;
    /**
     * Wait until the Godot editor is connected, binding the port first if
     * needed. Resolves true once connected, false when `timeoutMs` passes (or
     * the server shuts down) first. Used by the wait_for_editor tool.
     */
    waitForEditor(timeoutMs: number): Promise<boolean>;
    private waitForClient;
    /** Explains *why* there is no usable connection, without blaming the editor wrongly. */
    private disconnectedReason;
    /**
     * Try to bind a single WebSocketServer. Resolves once 'listening' fires,
     * rejects on bind error or if neither event arrives.
     *
     * The timeout matters: sendCommand now reaches connect() on every call, so a
     * socket that never fires either event would hang the tool call forever
     * rather than merely failing startup once.
     */
    private bindWebSocketServer;
    private attachConnectionHandler;
    disconnect(): void;
    isConnected(): boolean;
    getPort(): number;
    /**
     * `timeoutMs` overrides the default per-command deadline. Needed by commands
     * that legitimately run for minutes — a headless test suite, for instance —
     * which would otherwise be reported as failed while still running.
     */
    sendCommand(method: string, params?: Record<string, unknown>, timeoutMs?: number): Promise<unknown>;
    /**
     * Token the editor may demand before accepting commands. Optional and off by
     * default: when the editor does not ask, none of this runs.
     */
    private resolveAuthToken;
    private sendAuth;
    private handleMessage;
    private rejectAllPending;
    private startHeartbeat;
    private stopHeartbeat;
}
//# sourceMappingURL=godot-connection.d.ts.map