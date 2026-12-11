import { describe, it, expect } from "vitest";
import { MINIMAL_TOOLS, createFilteredServer } from "../src/utils/tool-filter.js";

describe("MINIMAL_TOOLS", () => {
  it("should contain exactly 35 tools", () => {
    expect(MINIMAL_TOOLS.size).toBe(35);
  });

  it("should include essential project tools", () => {
    expect(MINIMAL_TOOLS.has("get_project_info")).toBe(true);
    expect(MINIMAL_TOOLS.has("get_filesystem_tree")).toBe(true);
    expect(MINIMAL_TOOLS.has("search_files")).toBe(true);
  });

  it("should include essential scene tools", () => {
    expect(MINIMAL_TOOLS.has("get_scene_tree")).toBe(true);
    expect(MINIMAL_TOOLS.has("create_scene")).toBe(true);
    expect(MINIMAL_TOOLS.has("play_scene")).toBe(true);
    expect(MINIMAL_TOOLS.has("stop_scene")).toBe(true);
    expect(MINIMAL_TOOLS.has("save_scene")).toBe(true);
  });

  it("should include essential node tools", () => {
    expect(MINIMAL_TOOLS.has("add_node")).toBe(true);
    expect(MINIMAL_TOOLS.has("delete_node")).toBe(true);
    expect(MINIMAL_TOOLS.has("update_property")).toBe(true);
    expect(MINIMAL_TOOLS.has("get_node_properties")).toBe(true);
  });

  it("should include essential script tools", () => {
    expect(MINIMAL_TOOLS.has("read_script")).toBe(true);
    expect(MINIMAL_TOOLS.has("create_script")).toBe(true);
    expect(MINIMAL_TOOLS.has("edit_script")).toBe(true);
    expect(MINIMAL_TOOLS.has("validate_script")).toBe(true);
  });

  it("should include essential runtime tools", () => {
    expect(MINIMAL_TOOLS.has("get_game_scene_tree")).toBe(true);
    expect(MINIMAL_TOOLS.has("execute_game_script")).toBe(true);
    expect(MINIMAL_TOOLS.has("find_ui_elements")).toBe(true);
  });

  it("should NOT include extended tools", () => {
    // These are lite-only or full-only tools
    expect(MINIMAL_TOOLS.has("duplicate_node")).toBe(false);
    expect(MINIMAL_TOOLS.has("capture_frames")).toBe(false);
    expect(MINIMAL_TOOLS.has("list_scripts")).toBe(false);
    expect(MINIMAL_TOOLS.has("compare_screenshots")).toBe(false);
    expect(MINIMAL_TOOLS.has("reload_plugin")).toBe(false);
  });
});

describe("createFilteredServer", () => {
  it("should pass through allowed tools", () => {
    const registered: string[] = [];
    const mockServer = {
      tool: (name: string, ..._args: unknown[]) => {
        registered.push(name);
      },
    };
    const allowSet = new Set(["tool_a", "tool_c"]);
    const filtered = createFilteredServer(mockServer as any, allowSet);
    filtered.tool("tool_a" as any, "desc", {} as any, async () => ({}) as any);
    filtered.tool("tool_b" as any, "desc", {} as any, async () => ({}) as any);
    filtered.tool("tool_c" as any, "desc", {} as any, async () => ({}) as any);

    expect(registered).toEqual(["tool_a", "tool_c"]);
  });

  it("should block all tools when allowSet is empty", () => {
    const registered: string[] = [];
    const mockServer = {
      tool: (name: string) => { registered.push(name); },
    };
    const filtered = createFilteredServer(mockServer as any, new Set());
    filtered.tool("anything" as any, "desc", {} as any, async () => ({}) as any);

    expect(registered).toEqual([]);
  });

  it("should preserve non-tool properties", () => {
    const mockServer = {
      tool: () => {},
      connect: () => "connected",
      name: "test-server",
    };
    const filtered = createFilteredServer(mockServer as any, new Set());

    expect((filtered as any).name).toBe("test-server");
    expect((filtered as any).connect()).toBe("connected");
  });
});
