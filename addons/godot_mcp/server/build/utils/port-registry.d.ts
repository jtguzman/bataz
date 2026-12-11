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
export declare function normalizeProjectDir(path: string): string;
export declare function claimsFromEnv(env?: NodeJS.ProcessEnv): RegistryClaims;
export declare function defaultRegistryDirs(): string[];
/** Remove entries whose owning process has died (e.g. a crashed server). */
export declare function pruneStaleEntries(dirs?: string[]): void;
export declare function registerPort(port: number, dirs?: string[], claims?: RegistryClaims): void;
export declare function unregisterPort(port: number): void;
export declare function unregisterAllPorts(): void;
//# sourceMappingURL=port-registry.d.ts.map