import { z } from "zod";
import { formatErrorForMcp } from "../utils/errors.js";
export function registerEditorTools(server, godot) {
    server.tool("get_editor_errors", "Get recent errors and stack traces from the Godot editor log", {
        max_lines: z.number().optional().describe("Maximum log lines to scan for errors (default: 50)"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("get_editor_errors", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("get_output_log", "Read the full Godot editor Output panel content. Unlike get_editor_errors which filters for errors only, this returns all output including print() statements and warnings.", {
        max_lines: z.number().optional().describe("Maximum number of lines to return from the end (default: 100)"),
        filter: z.string().optional().describe("Filter lines containing this substring (case-sensitive)"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("get_output_log", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("get_editor_screenshot", "Capture a screenshot of the Godot editor window, or only its 3D or 2D viewport (source). By default it first waits while the editor is scanning the filesystem or showing an import/progress dialog (up to idle_timeout_sec), so the capture does not show the '(Re)Importing Assets' dialog. Use focus_node beforehand to frame a 3D object.", {
        save_path: z.string().optional().describe("Optional res:// or user:// path to save the screenshot as PNG file (e.g. 'res://screenshot.png'). When provided, the image is saved to disk and the file path is returned instead of base64 data."),
        source: z.enum(["editor", "viewport_3d", "viewport_2d"]).optional().describe("What to capture: the whole editor window (default), only the 3D viewport, or only the 2D canvas viewport. The 3D/2D viewports only render while their main screen is shown (focus_node switches to 3D)."),
        viewport_index: z.number().optional().describe("3D viewport index 0-3 for source 'viewport_3d' (default: 0)"),
        wait_for_idle: z.boolean().optional().describe("Wait for filesystem scans and progress dialogs (e.g. asset import) to finish before capturing (default: true)"),
        idle_timeout_sec: z.number().optional().describe("Maximum seconds to wait for the editor to become idle, 0-120 (default: 20). If it runs out, the capture is taken anyway and the response has busy_at_capture=true."),
    }, async (params) => {
        try {
            const waitSec = params.wait_for_idle === false ? 0 : Math.min(Math.max(params.idle_timeout_sec ?? 20, 0), 120);
            const result = await godot.sendCommand("get_editor_screenshot", params, waitSec * 1000 + 30000);
            const notes = [];
            if (typeof result?.waited_for_idle_ms === "number")
                notes.push(`waited ${result.waited_for_idle_ms} ms for the editor to become idle`);
            if (result?.warning)
                notes.push(String(result.warning));
            const suffix = notes.length ? ` — ${notes.join("; ")}` : "";
            if (result && typeof result === "object" && "saved_path" in result) {
                return {
                    content: [
                        {
                            type: "text",
                            text: `Screenshot saved: ${result.saved_path} (${result.width}x${result.height})${suffix}`,
                        },
                    ],
                };
            }
            if (result && typeof result === "object" && "image_base64" in result) {
                return {
                    content: [
                        {
                            type: "image",
                            data: result.image_base64,
                            mimeType: "image/png",
                        },
                        {
                            type: "text",
                            text: `Screenshot captured: ${result.width}x${result.height}${suffix}`,
                        },
                    ],
                };
            }
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("get_game_screenshot", "Capture a single screenshot of the running game (requires a scene to be playing). Good for checking static visual state (UI layout, scene composition, colors). For verifying animations or movement, use capture_frames instead — a single screenshot cannot confirm whether an animation is playing.", {
        save_path: z.string().optional().describe("Optional res:// or user:// path to save the screenshot as PNG file (e.g. 'res://screenshot.png'). When provided, the image is saved to disk and the file path is returned instead of base64 data."),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("get_game_screenshot", params);
            if (result && typeof result === "object" && "saved_path" in result) {
                return {
                    content: [
                        {
                            type: "text",
                            text: `Game screenshot saved: ${result.saved_path} (${result.width}x${result.height})${result.note ? ` (${result.note})` : ""}`,
                        },
                    ],
                };
            }
            if (result && typeof result === "object" && "image_base64" in result) {
                return {
                    content: [
                        {
                            type: "image",
                            data: result.image_base64,
                            mimeType: "image/png",
                        },
                        {
                            type: "text",
                            text: `Game screenshot: ${result.width}x${result.height}${result.note ? ` (${result.note})` : ""}`,
                        },
                    ],
                };
            }
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("execute_editor_script", "Execute arbitrary GDScript code inside the Godot editor process. Use _mcp_print() to output values. The code is GDScript, also in a C# (Godot .NET) project. As an accident guard — NOT a security boundary — the submitted source is string-matched for direct file/resource write APIs (ResourceSaver.save, FileAccess WRITE, ProjectSettings.save, ConfigFile.save, DirAccess mutations) and refused, because those bypass the per-command open-resource guards. The check inspects text only: code that builds such a call dynamically, or uses a destructive API not on the list, runs regardless. Prefer the dedicated tools (save_scene, create_script, etc.) for writes, or pass allow_unsafe_editor_io=true once you have verified no open editor resource will be overwritten.", {
        code: z.string().describe("GDScript code to execute. Use _mcp_print(value) to capture output. " +
            "The code runs inside a run() function with access to the full editor API."),
        allow_unsafe_editor_io: z.boolean().optional().describe("Override the file-write safety guard. Only set this when you are certain no open scene/script/shader will be overwritten by the script. Prefer the dedicated MCP tools for ordinary save flows."),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("execute_editor_script", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("clear_output", "Clear the Godot editor output panel", {}, async () => {
        try {
            const result = await godot.sendCommand("clear_output");
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("get_signals", "Get all signals of a node, including current connections", {
        node_path: z.string().describe("Path to the node to inspect"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("get_signals", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("reload_plugin", "Reload the Godot MCP Pro plugin (disable/re-enable). Connection will briefly drop and auto-reconnect. NOTE: This does NOT reload GDScript preload() caches. If you changed GDScript command files, use execute_editor_script with 'EditorInterface.restart_editor(true)' instead for a full editor restart.", {}, async () => {
        try {
            const result = await godot.sendCommand("reload_plugin");
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("reload_project", "Rescan the Godot project filesystem and reload changed scripts (no reconnection needed). Returns as soon as the scan starts, before new or changed assets are imported; use wait_for_import to wait for specific files.", {}, async () => {
        try {
            const result = await godot.sendCommand("reload_project");
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("compare_screenshots", "Compare two screenshots pixel-by-pixel and return a diff analysis. Returns changed pixel count, diff percentage, and a highlighted diff image. Useful for visual regression testing. Accepts file paths (res://, user://) or base64 PNG strings.", {
        image_a: z.string().describe("First image: file path (e.g. 'user://screenshot_a.png') or base64 PNG string"),
        image_b: z.string().describe("Second image: file path (e.g. 'user://screenshot_b.png') or base64 PNG string"),
        threshold: z.number().optional().describe("Color difference threshold (0-255, default: 10). Pixels with max channel difference below this are considered identical."),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("compare_screenshots", params);
            const content = [];
            // Add summary text
            content.push({
                type: "text",
                text: JSON.stringify({
                    identical: result.identical,
                    changed_pixels: result.changed_pixels,
                    total_pixels: result.total_pixels,
                    diff_percentage: result.diff_percentage,
                    threshold: result.threshold,
                    size: `${result.width}x${result.height}`,
                }, null, 2),
            });
            // Add diff image if there are differences
            if (result.diff_image_base64 && !result.identical) {
                content.push({
                    type: "image",
                    data: result.diff_image_base64,
                    mimeType: "image/png",
                });
            }
            return { content };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("set_auto_dismiss", "Enable or disable automatic dismissal of blocking editor dialogs (e.g. 'Reload from disk?', 'Save changes?'). Enable this before operations that modify files externally, and disable when done. Disabled by default.", {
        enabled: z.boolean().describe("true to enable auto-dismiss, false to disable"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("set_auto_dismiss", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("get_editor_camera", "Get the current 3D editor viewport camera position, rotation, and FOV. Use this to understand the current view before taking editor screenshots. On Godot 4.6+ the response also includes snap_3d {enabled, translate, rotate_degrees, scale_percent} from the 3D viewport's snap settings; the key is omitted on older versions.", {}, async () => {
        try {
            const result = await godot.sendCommand("get_editor_camera");
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("get_unsaved_state", "Report which open scenes and scripts have unsaved changes in the Godot editor. Returns unsaved_scenes, unsaved_scenes_source, unsaved_scripts, open_scenes, open_scripts and godot_version. On Godot 4.7+ both lists come from the editor API (unsaved_scenes_source: 'api'). Before 4.7, unsaved_scenes is read from the scene tabs' '(*)' marker (unsaved_scenes_source: 'scene_tabs') and is null only if the tabs cannot be matched to the open scenes; unsaved_scripts is null (unknown — NOT 'everything saved') with a note. Check this before writing files that are open in the editor, or before save_all.", {}, async () => {
        try {
            const result = await godot.sendCommand("get_unsaved_state");
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("save_all", "Save all open scenes and all modified script-editor buffers, then report what was unsaved before and what is still unsaved afterwards. Scene saving works on every supported Godot version; script saving requires Godot 4.7+ (on older versions scripts_saved is null with a note, and scripts=true alone returns an error). Script buffers are written as they are: if a script file changed on disk after its buffer was edited, the buffer overwrites it. Scenes that were never saved (no path) are skipped — use save_scene with a path for those.", {
        scenes: z.boolean().optional().describe("Save all open scenes (default: true)"),
        scripts: z.boolean().optional().describe("Save all modified script-editor buffers (default: true). Requires Godot 4.7+."),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("save_all", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("set_editor_camera", "Move the 3D editor viewport camera to a specific position and orientation. Use this to frame a view before taking editor screenshots to validate changes visually.", {
        position: z.object({
            x: z.number().describe("X position"),
            y: z.number().describe("Y position"),
            z: z.number().describe("Z position"),
        }).optional().describe("Camera world position"),
        rotation_degrees: z.object({
            x: z.number().describe("Pitch (degrees)"),
            y: z.number().describe("Yaw (degrees)"),
            z: z.number().describe("Roll (degrees)"),
        }).optional().describe("Camera rotation in degrees"),
        look_at: z.object({
            x: z.number().describe("Target X"),
            y: z.number().describe("Target Y"),
            z: z.number().describe("Target Z"),
        }).optional().describe("Point to look at (overrides rotation_degrees if both set)"),
        fov: z.number().optional().describe("Field of view in degrees (default: 75)"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("set_editor_camera", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("show_editor_dock", "Bring an editor dock or main screen to the front — 2D, 3D, Script, Game, the asset library, FileSystem, Inspector, Output, Animation, Debugger and so on — for example before get_editor_screenshot. Call it without 'name' to list what can be shown and what is visible now. Main screens work on every Godot version; the other docks need Godot 4.6+.", {
        name: z.string().optional().describe("Dock or main screen name as listed (case-insensitive), e.g. '3D', 'Script', 'Output'. Omit to list them."),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("show_editor_dock", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
}
//# sourceMappingURL=editor-tools.js.map