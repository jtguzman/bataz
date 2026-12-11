import { describe, it, expect } from "vitest";
import { execFileSync } from "child_process";
import { resolve } from "path";

const CLI = resolve(import.meta.dirname!, "../build/cli.js");

function run(...args: string[]): { stdout: string; stderr: string; exitCode: number } {
  try {
    const stdout = execFileSync("node", [CLI, ...args], {
      encoding: "utf-8",
      timeout: 5000,
      env: { ...process.env },
    });
    return { stdout, stderr: "", exitCode: 0 };
  } catch (err: any) {
    return {
      stdout: err.stdout || "",
      stderr: err.stderr || "",
      exitCode: err.status ?? 1,
    };
  }
}

describe("CLI --help", () => {
  it("shows main help with no args", () => {
    const { stdout, exitCode } = run("--help");
    expect(exitCode).toBe(0);
    expect(stdout).toContain("godot-cli");
    expect(stdout).toContain("Groups:");
    expect(stdout).toContain("project");
    expect(stdout).toContain("scene");
    expect(stdout).toContain("node");
    expect(stdout).toContain("script");
    expect(stdout).toContain("editor");
    expect(stdout).toContain("input");
    expect(stdout).toContain("runtime");
  });

  it("shows main help with no arguments at all", () => {
    const { stdout, exitCode } = run();
    expect(exitCode).toBe(0);
    expect(stdout).toContain("Groups:");
  });

  it("shows group help for 'node'", () => {
    const { stdout, exitCode } = run("node", "--help");
    expect(exitCode).toBe(0);
    expect(stdout).toContain("godot-cli node");
    expect(stdout).toContain("add");
    expect(stdout).toContain("delete");
    expect(stdout).toContain("get");
    expect(stdout).toContain("set");
  });

  it("shows group help when only group name given", () => {
    const { stdout, exitCode } = run("scene");
    expect(exitCode).toBe(0);
    expect(stdout).toContain("godot-cli scene");
    expect(stdout).toContain("Commands:");
  });

  it("shows command help for 'node add'", () => {
    const { stdout, exitCode } = run("node", "add", "--help");
    expect(exitCode).toBe(0);
    expect(stdout).toContain("godot-cli node add");
    expect(stdout).toContain("--type");
    expect(stdout).toContain("--name");
    expect(stdout).toContain("(required)");
  });

  it("shows command help for 'script edit'", () => {
    const { stdout, exitCode } = run("script", "edit", "--help");
    expect(exitCode).toBe(0);
    expect(stdout).toContain("--path");
    expect(stdout).toContain("--content");
    expect(stdout).toContain("--start_line");
  });
});

describe("CLI error handling", () => {
  it("rejects unknown group", () => {
    const { stderr, exitCode } = run("foobar");
    expect(exitCode).toBe(1);
    expect(stderr).toContain("Unknown group");
  });

  it("rejects unknown command in valid group", () => {
    const { stderr, exitCode } = run("node", "foobar");
    expect(exitCode).toBe(1);
    expect(stderr).toContain("Unknown command");
  });

  it("rejects missing required args", () => {
    const { stderr, exitCode } = run("node", "add");
    expect(exitCode).toBe(1);
    expect(stderr).toContain("Missing required option");
  });
});

describe("CLI all groups have help", () => {
  const groups = ["project", "scene", "node", "script", "editor", "input", "runtime"];

  for (const group of groups) {
    it(`'${group}' group shows help`, () => {
      const { stdout, exitCode } = run(group, "--help");
      expect(exitCode).toBe(0);
      expect(stdout).toContain(`godot-cli ${group}`);
      expect(stdout).toContain("Commands:");
    });
  }
});
