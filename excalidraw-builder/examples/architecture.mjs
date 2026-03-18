#!/usr/bin/env node
/**
 * Example: Claude × Obsidian Architecture Diagram
 * Run: node excalidraw-builder/examples/architecture.mjs
 */

import { Diagram } from "../index.mjs";
import { writeFileSync } from "fs";

const d = new Diagram("Claude × Obsidian Architecture");

// ── Layer 1: User Interface ──
const ui = d.section("USER INTERFACE", "blue");
ui.rect("vscode", "VSCode IDE", "blue");
ui.ellipse("user", "Developer", "yellow");
ui.rect("obsidian", "Obsidian App", "purple");

// ── Layer 2: Integration ──
const integration = d.section("INTEGRATION LAYER", "green");
integration.rect("cc", "Claude Code", "green");
integration.ellipse("ai", "Claude Opus 4.6", "dark");
integration.rect("nexus", "Nexus v5.3.1", "orange");

// ── Layer 3: MCP Protocol ──
const protocol = d.section("MCP PROTOCOL", "orange");
protocol.rect("mcp-client", "MCP Client", "teal");
protocol.diamond("connector", "connector.js", "yellow");
protocol.rect("mcp-server", "MCP Server", "teal");

// ── Layer 4: Tools & Data ──
const tools = d.section("TOOLS & DATA", "gray", { itemHeight: 50 });
tools.rect("cm", "content", "red", { fontSize: 16 });
tools.rect("sm", "search", "lime", { fontSize: 16 });
tools.rect("stm", "storage", "blue", { fontSize: 16 });
tools.rect("tm", "task", "violet", { fontSize: 16 });
tools.rect("mm", "memory", "orange", { fontSize: 16 });
tools.rect("cnv", "canvas", "teal", { fontSize: 16 });

// ── Arrows ──
d.arrow("vscode", "cc", "blue");
d.arrow("obsidian", "nexus", "purple");
d.arrow("cc", "ai", "dark", { style: "dotted", bidirectional: true });
d.arrow("cc", "mcp-client", "green");
d.arrow("mcp-client", "connector", "orange");
d.arrow("connector", "mcp-server", "orange");
d.arrow("nexus", "mcp-server", "orange");

// ── Output ──
const outputPath = process.argv[2] || "output.excalidraw.md";
writeFileSync(outputPath, d.toObsidianMd());
console.log(`✓ Generated: ${outputPath}`);
console.log(`  Elements: ${d.build().length}`);
