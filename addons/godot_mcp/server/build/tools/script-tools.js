import { z } from "zod";
import { formatErrorForMcp } from "../utils/errors.js";
export function registerScriptTools(server, godot) {
    server.tool("list_scripts", "List all GDScript/C#/shader files in the project with class info", {
        path: z.string().optional().describe("Root path to search (default: res://)"),
        recursive: z.boolean().optional().describe("Search recursively (default: true)"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("list_scripts", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("read_script", "Read the full content of a GDScript file", {
        path: z.string().describe("Path to the script (e.g. 'res://scripts/player.gd')"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("read_script", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("create_script", "Create a new GDScript (.gd) or C# (.cs) script with optional content or an auto-generated template. For .cs (Godot .NET): the class is named after the file (a different class_name is refused, as Godot requires), the template is `public partial class <File> : <extends>`, and when the project has no .csproj/.sln yet they are created like the editor's Create C# solution (reported in csharp_project_created); run build_csharp before attaching it. Restricted to .gd/.cs paths. Refuses to overwrite a script that is currently open in Godot's script editor unless force=true is set. On Godot 4.7+, when a forced write hits an open script, the editor buffer is reloaded from disk and the response reports editor_buffer_reloaded; if the buffer had unsaved edits Godot keeps them and the response says so (editor_buffer_reloaded: false + editor_buffer_warning).", {
        path: z.string().describe("Path for the new script (e.g. 'res://scripts/enemy_ai.gd'). Must be a .gd or .cs file."),
        content: z.string().optional().describe("Full script content. If empty, generates a template."),
        extends: z.string().optional().describe("Base class (default: 'Node'). Only used for template generation."),
        class_name: z.string().optional().describe("Class name to add. Only used for template generation. For .cs it must equal the file name (or be left out)."),
        force: z.boolean().optional().describe("Override the open-script-editor guard and write anyway. Use only when no editor buffer holds unsaved changes for the target path."),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("create_script", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("edit_script", "Edit a script using search-and-replace, full content replacement, line insertion, or 1-based inclusive line-range replacement. Restricted to .gd/.cs paths. Refuses to write a script that is currently open in Godot's script editor unless force=true is set. On Godot 4.7+, a forced edit of an open script reloads the editor buffer from disk and reports editor_buffer_reloaded (false + editor_buffer_warning when the buffer had unsaved edits Godot kept). Content is written VERBATIM — indentation is never adjusted, so supply it matching the file. For .gd the response reports valid_after_edit, parse_errors if the edit broke the file, and indentation_warning if the new content's indent style differs from the file's. A .cs edit is not compiled (that takes seconds): run validate_script or build_csharp afterwards.", {
        path: z.string().describe("Path to the script to edit. Must be a .gd or .cs file."),
        replacements: z
            .array(z.object({
            search: z.string().describe("Text to find"),
            replace: z.string().describe("Replacement text"),
            regex: z.boolean().optional().describe("Use regex for search (default: false)"),
        }))
            .optional()
            .describe("Array of search-and-replace operations"),
        content: z.string().optional().describe("Full replacement content (replaces entire file), or replacement lines when combined with start_line/end_line"),
        insert_at_line: z.number().optional().describe("Line number to insert text at (0-indexed)"),
        text: z.string().optional().describe("Text to insert (used with insert_at_line)"),
        start_line: z.number().optional().describe("1-based inclusive starting line for range replacement (used with content)"),
        end_line: z.number().optional().describe("1-based inclusive ending line for range replacement (defaults to start_line)"),
        force: z.boolean().optional().describe("Override the open-script-editor guard and write anyway."),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("edit_script", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("attach_script", "Attach a script (.gd, or .cs in Godot .NET) to a node in the current scene. Refused when the script's base class does not fit the node, and for a C# class that is not in the built assembly yet (run build_csharp first).", {
        node_path: z.string().describe("Path to the target node"),
        script_path: z.string().describe("Path to the script file (e.g. 'res://scripts/player.gd')"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("attach_script", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("build_csharp", "Build the project's C# code (Godot .NET) with the dotnet CLI, the same solution/.csproj and output folder the editor's Build button uses, and return the compiler's errors and warnings as data: file (res://), line, column, code (CS1002, CS0103...), message. The .NET editor reloads the new assembly by itself, so attach_script and play_scene see the classes after a successful build. Needs the .NET SDK 8+ (dotnet in its usual install folder or on PATH, or pass dotnet_path). The first build of a project restores Godot.NET.Sdk from NuGet and can take a minute. The editor keeps running while it builds.", {
        configuration: z.string().optional().describe("Build configuration (default: Debug, what the editor and play_scene use). Also ExportDebug / ExportRelease."),
        timeout_sec: z.number().optional().describe("Stop the build after this many seconds (default 300, max 1800)."),
        dotnet_path: z.string().optional().describe("Full path of the dotnet executable, when it is not in its usual install folder or on PATH."),
    }, async (params) => {
        try {
            const timeout = Math.min(Math.max(Number(params.timeout_sec ?? 300), 5), 1800) * 1000 + 30000;
            const result = await godot.sendCommand("build_csharp", params, timeout);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("validate_script", "Quick compile check of a script file on disk: valid: true/false, plus parse_errors with the real parser message on failure. Errors only, no warnings. For a .cs file it builds the C# project (build_csharp) and returns this file's compiler errors (valid; errors_in_other_files counts the rest). For analyzer warnings (unused variables, narrowing conversions, unsafe access...), indentation against the project setting, fixes, or code that is not written yet, use lint_gdscript. Rarely returns valid: null with indeterminate: true, when Godot skipped the compile because live instances hold the script — that means undetermined, NOT broken.", {
        path: z.string().describe("Path to the script to validate (e.g. 'res://scripts/player.gd')"),
    }, async (params) => {
        try {
            // A .cs file is checked by building the C# project, which takes longer.
            const isCs = String(params.path ?? "").toLowerCase().endsWith(".cs");
            const result = isCs
                ? await godot.sendCommand("validate_script", params, 330000)
                : await godot.sendCommand("validate_script", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("close_script", "Close a script's tab in Godot's script editor. Requires Godot 4.7+ (returns an error on older versions). Refuses when the script's editor buffer has unsaved changes unless discard_unsaved=true, because closing throws those changes away without asking. Use save_all first to keep them.", {
        path: z.string().describe("Path of the open script to close (e.g. 'res://scripts/player.gd'). Must be a .gd or .cs file."),
        discard_unsaved: z.boolean().optional().describe("Close even if the editor buffer has unsaved changes, discarding them (default: false)"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("close_script", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("reload_open_scripts", "Reload all scripts open in Godot's script editor from disk, e.g. after files were changed outside the editor. Requires Godot 4.7+ (returns an error on older versions). Buffers with unsaved edits are not reloaded; they are listed in kept_unsaved. Refuses when a buffer still holds edits from a failed save (Godot reports those as clean and would reload over them) unless discard_unsaved=true.", {
        discard_unsaved: z
            .boolean()
            .optional()
            .describe("Reload even over buffers whose edits could not be saved earlier, losing those edits (default: false)"),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("reload_open_scripts", params);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("get_open_scripts", "Get a list of scripts currently open in the Godot script editor", {}, async () => {
        try {
            const result = await godot.sendCommand("get_open_scripts");
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("lint_gdscript", "Check GDScript before writing it (pass code) or after (pass path) and get fixes. Returns errors and the analyzer's warnings with line, column and warning code (UNUSED_VARIABLE, NARROWING_CONVERSION, UNSAFE_METHOD_ACCESS... as enabled in the project's GDScript warning settings), each with a suggestion and the @warning_ignore line; style issues: indentation that does not match the project's setting (.editorconfig, else the editor's indent setting), mixed indentation, trailing whitespace, final newline, CRLF, lines over 100 characters; and fixed_content with the safe fixes applied (re-indentation, whitespace, unused variables/parameters renamed to _name), re-checked so the fix never adds an error. apply_fixes: true writes fixed_content to path. Uses the editor's built-in GDScript language server (the same analysis as the script editor); if it cannot be reached, falls back to a compile-only check and says so (analyzer: compile_only). Use validate_script for a quick yes/no on a file, this tool for everything else.", {
        path: z.string().optional().describe("The .gd file to check (after writing), or, with code, where the code will be written (so class_name and relative paths resolve as they will there)."),
        code: z.string().optional().describe("GDScript source to check before writing it. Nothing is written."),
        apply_fixes: z.boolean().optional().describe("Write fixed_content back to path (only with path, not with code). Refused if the fix would not parse. Default false."),
        indent: z.enum(["tabs", "spaces"]).optional().describe("Override the expected indentation (default: the project's .editorconfig, else the editor's text_editor/behavior/indent setting)."),
        indent_size: z.number().optional().describe("Spaces per level when indent is 'spaces' (default 4)."),
        timeout_sec: z.number().optional().describe("How long to wait for the language server (default 8, max 60)."),
        lsp_port: z.number().optional().describe("Port of this editor's GDScript language server, when it is not the one in Editor Settings > Network > Language Server (e.g. an editor started with --lsp-port). Also settable with the GODOT_MCP_LSP_PORT environment variable of the editor."),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("lint_gdscript", params, 90000);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
    server.tool("get_class_reference", "Look up Godot's class reference for the exact Godot version the editor runs: a class's description, inheritance, methods with full signatures (argument names, types, defaults, return type, const/static/virtual), properties with type, default, setter and getter, signals with arguments, constants, enums and theme items, each with its documentation. Also works for the project's class_name scripts (members only). Call it before using an API you are not sure of, instead of guessing names or arguments from memory: methods are renamed and changed between Godot versions. Pass member to get one method/property/signal in full, kind to list one category, include_inherited to include base classes, or search (without class_name) to find classes and members by name across the whole API. Offline: signatures come from ClassDB and descriptions from the editor's own documentation cache. language: 'csharp' shows C# member names.", {
        class_name: z.string().optional().describe("Class to look up, e.g. 'CharacterBody2D', 'Tween', '@GlobalScope' (global functions like lerp), '@GDScript', or a class_name from the project."),
        member: z.string().optional().describe("Only this member (method, property, signal, constant or enum), with its full description, e.g. 'move_and_slide'."),
        kind: z.enum(["all", "methods", "properties", "signals", "constants", "enums", "theme_items"]).optional().describe("Only one category of members (default: all)."),
        include_inherited: z.boolean().optional().describe("Also list members declared in base classes, marked with declared_in (default: false)."),
        search: z.string().optional().describe("Without class_name: find classes and members whose name contains this text, e.g. 'raycast' or 'look_at'."),
        detail: z.enum(["brief", "full", "none"]).optional().describe("Descriptions: 'brief' = first sentence (default for a whole class), 'full' (default with member), 'none' = signatures only."),
        language: z.enum(["gdscript", "csharp"]).optional().describe("Show signatures and code samples for GDScript (default) or C#."),
        max_members: z.number().optional().describe("Cap on the number of members returned (default 300)."),
    }, async (params) => {
        try {
            const result = await godot.sendCommand("get_class_reference", params, 60000);
            return { content: [{ type: "text", text: JSON.stringify(result, null, 2) }] };
        }
        catch (e) {
            return { content: [{ type: "text", text: formatErrorForMcp(e) }], isError: true };
        }
    });
}
//# sourceMappingURL=script-tools.js.map