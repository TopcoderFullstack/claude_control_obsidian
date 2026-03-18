/**
 * Excalidraw color presets
 * Each color has: stroke (border), fill (background), light (section bg)
 */
export const PALETTES = {
  blue:    { stroke: "#1971c2", fill: "#a5d8ff", light: "#dbe4ff" },
  green:   { stroke: "#2f9e44", fill: "#b2f2bb", light: "#d3f9d8" },
  red:     { stroke: "#e03131", fill: "#ffc9c9", light: "#ffe3e3" },
  orange:  { stroke: "#e8590c", fill: "#ffc078", light: "#fff3bf" },
  yellow:  { stroke: "#e67700", fill: "#ffec99", light: "#fff9db" },
  purple:  { stroke: "#7048e8", fill: "#d0bfff", light: "#e5dbff" },
  teal:    { stroke: "#0c8599", fill: "#99e9f2", light: "#c3fae8" },
  pink:    { stroke: "#c2255c", fill: "#fcc2d7", light: "#ffe0eb" },
  lime:    { stroke: "#5c940d", fill: "#d8f5a2", light: "#e9fac8" },
  gray:    { stroke: "#495057", fill: "#dee2e6", light: "#f1f3f5" },
  dark:    { stroke: "#1864ab", fill: "#74c0fc", light: "#d0ebff" },
  violet:  { stroke: "#9c36b5", fill: "#eebefa", light: "#f3d9fa" },
};

export function resolveColor(name) {
  if (typeof name === "object") return name; // already {stroke, fill, light}
  return PALETTES[name] || PALETTES.gray;
}
