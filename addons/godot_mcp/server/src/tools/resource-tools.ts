import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { z } from "zod";
import { GodotConnection } from "../godot-connection.js";
import { formatErrorForMcp } from "../utils/errors.js";

export function registerResourceTools(
  server: McpServer,
  godot: GodotConnection
): void {
  server.tool(
    "read_resource",
    "Read a .tres resource file and return its properties. Works with any Godot Resource type (StyleBox, Font, Theme, Material, etc.)",
    {
      path: z.string().describe("Path to the resource file (e.g. 'res://themes/main_theme.tres')"),
    },
    async (params) => {
      try {
        const result = await godot.sendCommand("read_resource", params);
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (e) {
        return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
      }
    }
  );

  server.tool(
    "edit_resource",
    "Edit properties of an existing .tres resource file. Changes are saved to disk immediately.",
    {
      path: z.string().describe("Path to the resource file (e.g. 'res://themes/main_theme.tres')"),
      properties: z.record(z.string(), z.union([z.string(), z.number(), z.boolean()])).describe("Properties to set as key-value pairs. Values auto-parsed for Vector2, Color, etc."),
    },
    async (params) => {
      try {
        const result = await godot.sendCommand("edit_resource", params);
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (e) {
        return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
      }
    }
  );

  server.tool(
    "create_resource",
    "Create a new .tres resource file of a given type with optional initial properties",
    {
      path: z.string().describe("Path to save the resource (e.g. 'res://resources/player_stats.tres')"),
      type: z.string().describe("Resource type to create (e.g. 'StyleBoxFlat', 'LabelSettings', 'Environment')"),
      properties: z.record(z.string(), z.union([z.string(), z.number(), z.boolean()])).optional().describe("Initial properties to set"),
      overwrite: z.boolean().optional().describe("Overwrite if file exists (default: false)"),
    },
    async (params) => {
      try {
        const result = await godot.sendCommand("create_resource", params);
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (e) {
        return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
      }
    }
  );

  server.tool(
    "get_resource_preview",
    "Get a visual preview of an image or texture resource as a PNG. Works with .png, .jpg, .webp, .svg image files and Texture2D resources.",
    {
      path: z.string().describe("Path to the resource (e.g. 'res://assets/player.png', 'res://icon.svg')"),
      max_size: z.number().optional().describe("Maximum width/height in pixels, preserving aspect ratio (default: 256)"),
    },
    async (params) => {
      try {
        const result = await godot.sendCommand("get_resource_preview", params) as Record<string, unknown>;
        if (result && typeof result === "object" && "image_base64" in result) {
          return {
            content: [
              {
                type: "image" as const,
                data: result.image_base64 as string,
                mimeType: "image/png",
              },
              {
                type: "text" as const,
                text: `Preview of ${result.path}: ${result.width}x${result.height}`,
              },
            ],
          };
        }
        return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
      } catch (e) {
        return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
      }
    }
  );

  server.tool(
    "wait_for_import",
    "Wait until files copied into the project are imported by the Godot editor. Triggers a filesystem scan (like reload_project) and then waits until every path is imported and up to date — its .import file and imported files exist and the source md5 Godot recorded matches the file on disk — and the editor is idle (no scan, no import progress dialog). Files that need no import (.tres, .tscn, .gd, ...) only need to appear in the editor filesystem. If the editor goes idle with files still pending, it rescans once and then asks Godot to import them directly. Returns per-file state (imported, ready, pending, stale, failed, missing); the call is an error when not everything was imported before timeout_sec.",
    {
      paths: z
        .union([z.array(z.string()), z.string()])
        .describe("res:// paths of the files to wait for (e.g. ['res://assets/chest.glb', 'res://assets/chest_BaseColor.png'])"),
      timeout_sec: z.number().optional().describe("Maximum seconds to wait, 1-600 (default: 60)"),
      scan: z.boolean().optional().describe("Start a filesystem scan first (default: true). Set false if a scan was already triggered."),
    },
    async (params) => {
      try {
        const timeoutSec = Math.min(Math.max(params.timeout_sec ?? 60, 1), 600);
        const result = (await godot.sendCommand(
          "wait_for_import",
          params,
          timeoutSec * 1000 + 15000
        )) as Record<string, unknown>;
        const text = JSON.stringify(result, null, 2);
        if (result && typeof result === "object" && result.all_imported === false) {
          return { content: [{ type: "text", text }], isError: true };
        }
        return { content: [{ type: "text", text }] };
      } catch (e) {
        return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
      }
    }
  );
}
