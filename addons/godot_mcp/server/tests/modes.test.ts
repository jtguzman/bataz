import { describe, it, expect } from "vitest";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { z } from "zod";
import {
  MINIMAL_TOOLS,
  THREED_EXCLUDED_TOOLS,
  THREED_TOOL_LIMIT,
  createExcludingServer,
  createFilteredServer,
} from "../src/utils/tool-filter.js";

// Import all register functions to test actual tool registration
import { registerProjectTools } from "../src/tools/project-tools.js";
import { registerSceneTools } from "../src/tools/scene-tools.js";
import { registerNodeTools } from "../src/tools/node-tools.js";
import { registerScriptTools } from "../src/tools/script-tools.js";
import { registerEditorTools } from "../src/tools/editor-tools.js";
import { registerInputTools } from "../src/tools/input-tools.js";
import { registerRuntimeTools } from "../src/tools/runtime-tools.js";
import { registerInputMapTools } from "../src/tools/input-map-tools.js";
import { registerAnimationTools } from "../src/tools/animation-tools.js";
import { registerAnimationTreeTools } from "../src/tools/animation-tree-tools.js";
import { registerAudioTools } from "../src/tools/audio-tools.js";
import { registerBatchTools } from "../src/tools/batch-tools.js";
import { registerExportTools } from "../src/tools/export-tools.js";
import { registerNavigationTools } from "../src/tools/navigation-tools.js";
import { registerParticleTools } from "../src/tools/particle-tools.js";
import { registerPhysicsTools } from "../src/tools/physics-tools.js";
import { registerProfilingTools } from "../src/tools/profiling-tools.js";
import { registerResourceTools } from "../src/tools/resource-tools.js";
import { registerScene3DTools } from "../src/tools/scene-3d-tools.js";
import { registerShaderTools } from "../src/tools/shader-tools.js";
import { registerTestTools } from "../src/tools/test-tools.js";
import { registerThemeTools } from "../src/tools/theme-tools.js";
import { registerTilemapTools } from "../src/tools/tilemap-tools.js";
import { registerAnalysisTools } from "../src/tools/analysis-tools.js";
import { registerConnectionTools } from "../src/tools/connection-tools.js";

// Spy on McpServer.tool() to count registrations
function createCountingServer(): { server: McpServer; getToolNames: () => string[] } {
  const toolNames: string[] = [];
  const server = new McpServer({ name: "test", version: "0.0.0" });
  const originalTool = server.tool.bind(server);

  server.tool = function (name: string, ...args: unknown[]) {
    toolNames.push(name);
    return (originalTool as Function)(name, ...args);
  } as typeof server.tool;

  return { server, getToolNames: () => toolNames };
}

// Same but with filter proxy
function createFilteredCountingServer(
  allowSet: Set<string>
): { server: McpServer; getToolNames: () => string[] } {
  const toolNames: string[] = [];
  const realServer = new McpServer({ name: "test", version: "0.0.0" });
  const originalTool = realServer.tool.bind(realServer);

  realServer.tool = function (name: string, ...args: unknown[]) {
    toolNames.push(name);
    return (originalTool as Function)(name, ...args);
  } as typeof realServer.tool;

  const proxy = createFilteredServer(realServer, allowSet);
  return { server: proxy, getToolNames: () => toolNames };
}

// Fake GodotConnection that won't actually connect
const fakeGodot = {
  sendCommand: async () => ({}),
  connect: async () => {},
  disconnect: () => {},
  isConnected: () => false,
  getPort: () => 6505,
} as any;

const coreRegisters = [
  registerProjectTools,
  registerSceneTools,
  registerNodeTools,
  registerScriptTools,
  registerEditorTools,
  registerInputTools,
  registerRuntimeTools,
  registerInputMapTools,
];

const extendedRegisters = [
  registerAnimationTools,
  registerAnimationTreeTools,
  registerAudioTools,
  registerBatchTools,
  registerExportTools,
  registerNavigationTools,
  registerParticleTools,
  registerPhysicsTools,
  registerProfilingTools,
  registerResourceTools,
  registerScene3DTools,
  registerShaderTools,
  registerTestTools,
  registerThemeTools,
  registerTilemapTools,
  registerAnalysisTools,
  registerConnectionTools,
];

describe("Full mode", () => {
  it("registers all tools (core + extended)", () => {
    const { server, getToolNames } = createCountingServer();
    for (const register of [...coreRegisters, ...extendedRegisters]) {
      register(server, fakeGodot);
    }
    const names = getToolNames();
    expect(names.length).toBeGreaterThan(150);
    // No duplicates
    expect(new Set(names).size).toBe(names.length);
  });
});

describe("Lite mode", () => {
  it("registers only core tools (~90)", () => {
    const { server, getToolNames } = createCountingServer();
    for (const register of coreRegisters) {
      register(server, fakeGodot);
    }
    const names = getToolNames();
    expect(names.length).toBeGreaterThanOrEqual(75);
    // Lite is meant for clients with a 100-tool limit; keep headroom.
    expect(names.length).toBeLessThanOrEqual(95);
  });
});

describe("3D mode", () => {
  const threeDRegisters = [
    ...coreRegisters,
    registerPhysicsTools,
    registerAnimationTreeTools,
    registerNavigationTools,
  ];

  function register3D() {
    const { server, getToolNames } = createCountingServer();
    const proxy = createExcludingServer(server, THREED_EXCLUDED_TOOLS);
    for (const register of threeDRegisters) register(proxy, fakeGodot);
    return getToolNames();
  }

  it("stays within the 100-tool cap it exists for", () => {
    const names = register3D();
    expect(names.length).toBeLessThanOrEqual(THREED_TOOL_LIMIT);
    expect(new Set(names).size).toBe(names.length);
  });

  it("excludes only tools that actually exist (no typos)", () => {
    const { server, getToolNames } = createCountingServer();
    for (const register of threeDRegisters) register(server, fakeGodot);
    const all = new Set(getToolNames());
    for (const name of THREED_EXCLUDED_TOOLS) {
      expect(all.has(name), `THREED_EXCLUDED_TOOLS contains unknown "${name}"`).toBe(true);
    }
  });

  it("keeps every 3D-specific tool", () => {
    const names = new Set(register3D());
    for (const name of ["setup_physics_body", "setup_ik_modifier", "setup_navigation_region"]) {
      expect(names.has(name)).toBe(true);
    }
  });
});

describe("Minimal mode", () => {
  it("registers exactly 35 tools via filter proxy", () => {
    const { server, getToolNames } = createFilteredCountingServer(MINIMAL_TOOLS);
    for (const register of coreRegisters) {
      register(server, fakeGodot);
    }
    const names = getToolNames();
    expect(names.length).toBe(35);
  });

  it("all registered tools are in MINIMAL_TOOLS set", () => {
    const { server, getToolNames } = createFilteredCountingServer(MINIMAL_TOOLS);
    for (const register of coreRegisters) {
      register(server, fakeGodot);
    }
    for (const name of getToolNames()) {
      expect(MINIMAL_TOOLS.has(name)).toBe(true);
    }
  });

  it("all MINIMAL_TOOLS are actually registered (no typos)", () => {
    // Get all core tool names
    const { server: fullServer, getToolNames: getFullNames } = createCountingServer();
    for (const register of coreRegisters) {
      register(fullServer, fakeGodot);
    }
    const allCoreNames = new Set(getFullNames());

    // Every minimal tool should exist in core tools
    for (const name of MINIMAL_TOOLS) {
      expect(allCoreNames.has(name), `MINIMAL_TOOLS contains "${name}" which is not a registered core tool`).toBe(true);
    }
  });
});
