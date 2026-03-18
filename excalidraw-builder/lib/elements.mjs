/**
 * Excalidraw element factory functions.
 * Each function returns one or more raw Excalidraw elements with sensible defaults.
 * All optional properties can be overridden via the `opts` parameter.
 */

import { resolveColor } from "./colors.mjs";

let _seed = 1000;
const nextSeed = () => _seed++;

// ─── Internal helpers ───

function base(type, id, x, y, w, h, color, opts = {}) {
  const c = resolveColor(color);
  return {
    id,
    type,
    x,
    y,
    width: w,
    height: h,
    angle: 0,
    strokeColor: opts.strokeColor || c.stroke,
    backgroundColor: opts.backgroundColor || c.fill,
    fillStyle: opts.fillStyle || "solid",
    strokeWidth: opts.strokeWidth ?? 2,
    strokeStyle: opts.strokeStyle || "solid",
    roughness: opts.roughness ?? 1,
    opacity: opts.opacity ?? 100,
    roundness: opts.roundness === undefined
      ? (type === "ellipse" || type === "diamond" ? { type: 2 } : { type: 3 })
      : opts.roundness,
    seed: opts.seed ?? nextSeed(),
    version: 2,
    versionNonce: nextSeed(),
    isDeleted: false,
    groupIds: opts.groupIds || [],
    frameId: null,
    boundElements: null, // will be patched by linkText / linkArrow
    link: null,
    locked: false,
    updated: Date.now(),
  };
}

function textEl(id, text, x, y, color, opts = {}) {
  const c = resolveColor(color);
  return {
    id,
    type: "text",
    x,
    y,
    width: opts.width || text.length * 12,
    height: opts.height || 30,
    angle: 0,
    strokeColor: opts.textColor || c.stroke,
    backgroundColor: "transparent",
    fillStyle: "solid",
    strokeWidth: 1,
    strokeStyle: "solid",
    roughness: 0,
    opacity: opts.opacity ?? 100,
    roundness: null,
    seed: opts.seed ?? nextSeed(),
    version: 2,
    versionNonce: nextSeed(),
    isDeleted: false,
    groupIds: opts.groupIds || [],
    frameId: null,
    boundElements: null,
    link: null,
    locked: false,
    updated: Date.now(),
    text,
    fontSize: opts.fontSize || 20,
    fontFamily: opts.fontFamily || 1, // 1=hand, 3=monospace
    textAlign: opts.textAlign || "center",
    verticalAlign: opts.verticalAlign || "middle",
    containerId: opts.containerId || null,
    originalText: text,
    autoResize: true,
    lineHeight: opts.lineHeight || 1.25,
  };
}

// ─── Public API ───

/**
 * Create a rectangle with centered text.
 * Returns [rectElement, textElement]
 */
export function rect(id, text, x, y, w = 200, h = 80, color = "blue", opts = {}) {
  const r = base("rectangle", id, x, y, w, h, color, opts);
  const tid = `t-${id}`;
  const t = textEl(tid, text, x + w * 0.1, y + h * 0.3, color, {
    fontSize: opts.fontSize || 22,
    containerId: id,
    ...opts,
  });
  r.boundElements = [{ id: tid, type: "text" }];
  return [r, t];
}

/**
 * Create an ellipse with centered text.
 * Returns [ellipseElement, textElement]
 */
export function ellipse(id, text, x, y, w = 180, h = 110, color = "orange", opts = {}) {
  const e = base("ellipse", id, x, y, w, h, color, opts);
  const tid = `t-${id}`;
  const t = textEl(tid, text, x + w * 0.15, y + h * 0.35, color, {
    fontSize: opts.fontSize || 20,
    containerId: id,
    ...opts,
  });
  e.boundElements = [{ id: tid, type: "text" }];
  return [e, t];
}

/**
 * Create a diamond with centered text.
 * Returns [diamondElement, textElement]
 */
export function diamond(id, text, x, y, w = 180, h = 120, color = "yellow", opts = {}) {
  const d = base("diamond", id, x, y, w, h, color, opts);
  const tid = `t-${id}`;
  const t = textEl(tid, text, x + w * 0.2, y + h * 0.4, color, {
    fontSize: opts.fontSize || 16,
    fontFamily: 3,
    containerId: id,
    ...opts,
  });
  d.boundElements = [{ id: tid, type: "text" }];
  return [d, t];
}

/**
 * Create a standalone text element (not bound to a container).
 */
export function text(id, content, x, y, color = "gray", opts = {}) {
  return [textEl(id, content, x, y, color, opts)];
}

/**
 * Create an arrow between two points or bound to elements.
 * opts.from / opts.to: element IDs to bind to
 * opts.bidirectional: add arrowhead on both ends
 */
export function arrow(id, x, y, points, color = "gray", opts = {}) {
  const c = resolveColor(color);
  const el = {
    id,
    type: "arrow",
    x,
    y,
    width: 0,
    height: 0,
    angle: 0,
    strokeColor: opts.strokeColor || c.stroke,
    backgroundColor: "transparent",
    fillStyle: "solid",
    strokeWidth: opts.strokeWidth ?? 2,
    strokeStyle: opts.strokeStyle || "solid",
    roughness: opts.roughness ?? 1,
    opacity: opts.opacity ?? 100,
    roundness: { type: 2 },
    seed: opts.seed ?? nextSeed(),
    version: 2,
    versionNonce: nextSeed(),
    isDeleted: false,
    groupIds: [],
    frameId: null,
    boundElements: null,
    link: null,
    locked: false,
    updated: Date.now(),
    points,
    lastCommittedPoint: null,
    startBinding: opts.from
      ? { elementId: opts.from, focus: 0, gap: 1 }
      : null,
    endBinding: opts.to
      ? { elementId: opts.to, focus: 0, gap: 1 }
      : null,
    startArrowhead: opts.bidirectional ? "arrow" : null,
    endArrowhead: "arrow",
  };
  return [el];
}

/**
 * Create a section background (light-colored rectangle with dashed border).
 */
export function sectionBg(id, x, y, w, h, color = "blue", opts = {}) {
  const c = resolveColor(color);
  return [base("rectangle", id, x, y, w, h, color, {
    backgroundColor: c.light,
    strokeWidth: 1,
    strokeStyle: "dashed",
    roughness: 0,
    opacity: opts.opacity ?? 40,
    roundness: { type: 3 },
    ...opts,
  })];
}

/**
 * Create a section label (small monospace text).
 */
export function sectionLabel(id, content, x, y, color = "blue", opts = {}) {
  return [textEl(id, content, x, y, color, {
    fontSize: 12,
    fontFamily: 3,
    opacity: 60,
    textAlign: "left",
    verticalAlign: "top",
    ...opts,
  })];
}

/**
 * Reset the seed counter (for deterministic output).
 */
export function resetSeed(start = 1000) {
  _seed = start;
}
