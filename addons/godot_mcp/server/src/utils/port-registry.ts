import { mkdirSync, readdirSync, readFileSync, unlinkSync, writeFileSync } from "fs";
import { homedir, tmpdir } from "os";
import { dirname, join, resolve } from "path";

/**
 * Port registry: tells the Godot plugin which ports have a live MCP server.
 *
 * The plugin used to dial every port in 6505-6514 every 3 seconds. Each dial
 * to a port with nobody listening costs a TCP connection attempt, and on
 * macOS 27 those attempts make Godot print "Unable to set TCP no delay
 * option" over and over. With the registry, the plugin only dials ports that
 * a server has announced here.
 *
 * Each entry is a file named after the port, holding {"pid","port"}. It is
 * written in two places because Node and Godot do not always agree on the
 * temp folder (Node reads $TMPDIR, Godot on macOS asks the OS directly):
 *   <home>/.godot-mcp-pro/ports/<port>
 *   <os temp>/godot-mcp-pro/ports/<port>
 * Everything here is best effort: a failed write only means the plugin falls
 * back to finding the server by scanning, never that the server stops working.
 *
 * Optional claims in the entry (plugin v1.19.0+ honours them; older plugins
 * ignore unknown keys):
 *   "exclusive": true — set by GODOT_MCP_EXCLUSIVE=1. While this server is
 *     announced, a matching editor talks to it alone and drops other servers.
 *   "project": "<dir>" — set by GODOT_MCP_PROJECT. Only the editor with that
 *     project open dials this server.
 */

export interface RegistryClaims {
  exclusive?: boolean;
  project?: string;
}

/** Normalised project directory: absolute, forward slashes, no project.godot. */
export function normalizeProjectDir(path: string): string {
  let d = resolve(path.trim());
  if (/^project\.godot$/i.test(d.split(/[\\/]/).pop() ?? "")) d = dirname(d);
  return d.replace(/\\/g, "/").replace(/\/+$/, "");
}

export function claimsFromEnv(env: NodeJS.ProcessEnv = process.env): RegistryClaims {
  const claims: RegistryClaims = {};
  const exclusive = (env.GODOT_MCP_EXCLUSIVE ?? "").trim().toLowerCase();
  if (exclusive !== "" && exclusive !== "0" && exclusive !== "false" && exclusive !== "no") {
    claims.exclusive = true;
  }
  const project = (env.GODOT_MCP_PROJECT ?? "").trim();
  if (project) claims.project = normalizeProjectDir(project);
  return claims;
}

export function defaultRegistryDirs(): string[] {
  const dirs: string[] = [];
  try {
    dirs.push(join(homedir(), ".godot-mcp-pro", "ports"));
  } catch {
    // no resolvable home directory
  }
  try {
    dirs.push(join(tmpdir(), "godot-mcp-pro", "ports"));
  } catch {
    // no resolvable temp directory
  }
  return [...new Set(dirs)];
}

function isPidAlive(pid: number): boolean {
  if (!Number.isInteger(pid) || pid <= 0) return false;
  try {
    process.kill(pid, 0);
    return true;
  } catch (err) {
    // EPERM: the process exists but belongs to someone else.
    return (err as NodeJS.ErrnoException).code === "EPERM";
  }
}

function readEntryPid(file: string): number | null {
  try {
    const data = JSON.parse(readFileSync(file, "utf8")) as { pid?: unknown };
    return typeof data.pid === "number" ? data.pid : null;
  } catch {
    return null;
  }
}

const registered = new Map<number, string[]>(); // port -> files written
let exitHooksInstalled = false;

function installExitHooks(): void {
  if (exitHooksInstalled) return;
  exitHooksInstalled = true;
  process.once("exit", unregisterAllPorts);
  // A signal skips the 'exit' event. Clean up, then re-raise the signal so
  // the process still dies the way it would have without this handler.
  for (const sig of ["SIGINT", "SIGTERM", "SIGHUP"] as const) {
    try {
      process.once(sig, () => {
        unregisterAllPorts();
        // Only re-raise when nobody else handles this signal; otherwise the
        // other handlers decide what happens, exactly as before.
        if (process.listenerCount(sig) === 0) process.kill(process.pid, sig);
      });
    } catch {
      // signal not supported on this platform
    }
  }
}

/** Remove entries whose owning process has died (e.g. a crashed server). */
export function pruneStaleEntries(dirs: string[] = defaultRegistryDirs()): void {
  for (const dir of dirs) {
    let names: string[];
    try {
      names = readdirSync(dir);
    } catch {
      continue;
    }
    for (const name of names) {
      if (!/^\d+$/.test(name)) continue;
      const file = join(dir, name);
      const pid = readEntryPid(file);
      if (pid !== null && pid !== process.pid && isPidAlive(pid)) continue;
      if (pid === process.pid && registered.has(Number(name))) continue;
      try {
        unlinkSync(file);
      } catch {
        // already gone, or not ours to delete
      }
    }
  }
}

export function registerPort(
  port: number,
  dirs: string[] = defaultRegistryDirs(),
  claims: RegistryClaims = claimsFromEnv()
): void {
  pruneStaleEntries(dirs);
  const body = JSON.stringify({
    pid: process.pid,
    port,
    ...(claims.exclusive ? { exclusive: true } : {}),
    ...(claims.project ? { project: claims.project } : {}),
  });
  const written: string[] = [];
  for (const dir of dirs) {
    try {
      mkdirSync(dir, { recursive: true });
      const file = join(dir, String(port));
      writeFileSync(file, body);
      written.push(file);
    } catch {
      // best effort; see the module comment
    }
  }
  if (written.length > 0) {
    registered.set(port, [...(registered.get(port) ?? []), ...written]);
    installExitHooks();
  }
}

export function unregisterPort(port: number): void {
  const files = registered.get(port);
  if (!files) return;
  registered.delete(port);
  for (const file of files) {
    // Only delete the entry if it is still ours: another server may have
    // bound this port after us and overwritten it.
    if (readEntryPid(file) !== process.pid) continue;
    try {
      unlinkSync(file);
    } catch {
      // already gone
    }
  }
}

export function unregisterAllPorts(): void {
  for (const port of [...registered.keys()]) unregisterPort(port);
}
