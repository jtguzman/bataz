import { mkdirSync, readdirSync, readFileSync, unlinkSync, writeFileSync } from "fs";
import { homedir, tmpdir } from "os";
import { dirname, join, resolve } from "path";
/** Normalised project directory: absolute, forward slashes, no project.godot. */
export function normalizeProjectDir(path) {
    let d = resolve(path.trim());
    if (/^project\.godot$/i.test(d.split(/[\\/]/).pop() ?? ""))
        d = dirname(d);
    return d.replace(/\\/g, "/").replace(/\/+$/, "");
}
export function claimsFromEnv(env = process.env) {
    const claims = {};
    const exclusive = (env.GODOT_MCP_EXCLUSIVE ?? "").trim().toLowerCase();
    if (exclusive !== "" && exclusive !== "0" && exclusive !== "false" && exclusive !== "no") {
        claims.exclusive = true;
    }
    const project = (env.GODOT_MCP_PROJECT ?? "").trim();
    if (project)
        claims.project = normalizeProjectDir(project);
    return claims;
}
export function defaultRegistryDirs() {
    const dirs = [];
    try {
        dirs.push(join(homedir(), ".godot-mcp-pro", "ports"));
    }
    catch {
        // no resolvable home directory
    }
    try {
        dirs.push(join(tmpdir(), "godot-mcp-pro", "ports"));
    }
    catch {
        // no resolvable temp directory
    }
    return [...new Set(dirs)];
}
function isPidAlive(pid) {
    if (!Number.isInteger(pid) || pid <= 0)
        return false;
    try {
        process.kill(pid, 0);
        return true;
    }
    catch (err) {
        // EPERM: the process exists but belongs to someone else.
        return err.code === "EPERM";
    }
}
function readEntryPid(file) {
    try {
        const data = JSON.parse(readFileSync(file, "utf8"));
        return typeof data.pid === "number" ? data.pid : null;
    }
    catch {
        return null;
    }
}
const registered = new Map(); // port -> files written
let exitHooksInstalled = false;
function installExitHooks() {
    if (exitHooksInstalled)
        return;
    exitHooksInstalled = true;
    process.once("exit", unregisterAllPorts);
    // A signal skips the 'exit' event. Clean up, then re-raise the signal so
    // the process still dies the way it would have without this handler.
    for (const sig of ["SIGINT", "SIGTERM", "SIGHUP"]) {
        try {
            process.once(sig, () => {
                unregisterAllPorts();
                // Only re-raise when nobody else handles this signal; otherwise the
                // other handlers decide what happens, exactly as before.
                if (process.listenerCount(sig) === 0)
                    process.kill(process.pid, sig);
            });
        }
        catch {
            // signal not supported on this platform
        }
    }
}
/** Remove entries whose owning process has died (e.g. a crashed server). */
export function pruneStaleEntries(dirs = defaultRegistryDirs()) {
    for (const dir of dirs) {
        let names;
        try {
            names = readdirSync(dir);
        }
        catch {
            continue;
        }
        for (const name of names) {
            if (!/^\d+$/.test(name))
                continue;
            const file = join(dir, name);
            const pid = readEntryPid(file);
            if (pid !== null && pid !== process.pid && isPidAlive(pid))
                continue;
            if (pid === process.pid && registered.has(Number(name)))
                continue;
            try {
                unlinkSync(file);
            }
            catch {
                // already gone, or not ours to delete
            }
        }
    }
}
export function registerPort(port, dirs = defaultRegistryDirs(), claims = claimsFromEnv()) {
    pruneStaleEntries(dirs);
    const body = JSON.stringify({
        pid: process.pid,
        port,
        ...(claims.exclusive ? { exclusive: true } : {}),
        ...(claims.project ? { project: claims.project } : {}),
    });
    const written = [];
    for (const dir of dirs) {
        try {
            mkdirSync(dir, { recursive: true });
            const file = join(dir, String(port));
            writeFileSync(file, body);
            written.push(file);
        }
        catch {
            // best effort; see the module comment
        }
    }
    if (written.length > 0) {
        registered.set(port, [...(registered.get(port) ?? []), ...written]);
        installExitHooks();
    }
}
export function unregisterPort(port) {
    const files = registered.get(port);
    if (!files)
        return;
    registered.delete(port);
    for (const file of files) {
        // Only delete the entry if it is still ours: another server may have
        // bound this port after us and overwritten it.
        if (readEntryPid(file) !== process.pid)
            continue;
        try {
            unlinkSync(file);
        }
        catch {
            // already gone
        }
    }
}
export function unregisterAllPorts() {
    for (const port of [...registered.keys()])
        unregisterPort(port);
}
//# sourceMappingURL=port-registry.js.map