/**
 * High-level diagram builder.
 * Handles automatic layout, arrow routing, and section backgrounds.
 *
 * Usage:
 *   const d = new Diagram("My Title");
 *   const s1 = d.section("User Layer", "blue");
 *   s1.rect("vscode", "VSCode IDE", "blue");
 *   s1.ellipse("user", "Developer", "orange");
 *   s1.rect("obsidian", "Obsidian App", "purple");
 *
 *   d.arrow("vscode", "cc", "blue");
 *   d.arrow("cc", "ai", "dark", { style: "dotted", bidirectional: true });
 *
 *   const elements = d.build();
 */

import * as el from "./elements.mjs";
import { resolveColor } from "./colors.mjs";

// ─── Layout constants (all overridable via Diagram options) ───
const DEFAULTS = {
  startX: 50,
  startY: 80,
  sectionGap: 30,         // gap between sections
  sectionPaddingX: 40,    // padding inside section
  sectionPaddingTop: 35,  // space for label
  sectionPaddingBottom: 20,
  itemGap: 40,            // horizontal gap between items in a row
  itemWidth: 200,
  itemHeight: 80,
  sectionWidth: 1100,     // total section width
  titleFontSize: 36,
};

class Section {
  constructor(label, color, index, opts = {}) {
    this.label = label;
    this.color = color;
    this.index = index;
    this.items = [];
    this.opts = opts;
    this.itemHeight = opts.itemHeight || DEFAULTS.itemHeight;
  }

  /**
   * Add a rectangle to this section.
   * col: column position (0-based). Auto-positioned if omitted.
   */
  rect(id, text, color = this.color, opts = {}) {
    this.items.push({ shape: "rect", id, text, color, opts });
    return this;
  }

  /** Add an ellipse to this section. */
  ellipse(id, text, color = this.color, opts = {}) {
    this.items.push({ shape: "ellipse", id, text, color, opts });
    return this;
  }

  /** Add a diamond to this section. */
  diamond(id, text, color = this.color, opts = {}) {
    this.items.push({ shape: "diamond", id, text, color, opts });
    return this;
  }
}

export class Diagram {
  constructor(title = "", opts = {}) {
    this.title = title;
    this.opts = { ...DEFAULTS, ...opts };
    this.sections = [];
    this.arrows = [];
    this.extras = []; // manually placed elements
    this._elementMap = new Map(); // id → {x, y, w, h, centerX, centerY}
  }

  /** Create a new section. Items added to the section are auto-laid-out. */
  section(label, color = "blue", opts = {}) {
    const s = new Section(label, color, this.sections.length, opts);
    this.sections.push(s);
    return s;
  }

  /**
   * Connect two elements by ID.
   * Direction is auto-detected (vertical if same column, horizontal otherwise).
   */
  arrow(fromId, toId, color = "gray", opts = {}) {
    this.arrows.push({ fromId, toId, color, opts });
    return this;
  }

  /** Add raw elements (for anything the builder doesn't cover). */
  addRaw(...elements) {
    this.extras.push(...elements);
    return this;
  }

  /** Build all elements and return the flat array. */
  build() {
    el.resetSeed(1000);
    const allElements = [];
    const { startX, startY, sectionGap, sectionPaddingX, sectionPaddingTop,
            sectionPaddingBottom, itemGap, itemWidth, sectionWidth, titleFontSize } = this.opts;

    // ── Title ──
    let currentY = startY;
    if (this.title) {
      allElements.push(...el.text("title", this.title, startX + 100, currentY - 55, "gray", {
        fontSize: titleFontSize,
        textColor: "#1e1e1e",
        textAlign: "center",
      }));
      currentY += 5;
    }

    // ── Sections ──
    for (const section of this.sections) {
      const itemH = section.itemHeight;
      const sectionH = sectionPaddingTop + itemH + sectionPaddingBottom;
      const sectionX = startX;

      // Background
      allElements.push(...el.sectionBg(
        `bg-${section.index}`, sectionX, currentY, sectionWidth, sectionH, section.color, section.opts
      ));

      // Label
      allElements.push(...el.sectionLabel(
        `label-${section.index}`, section.label,
        sectionX + 10, currentY + 5, section.color
      ));

      // Items
      const itemCount = section.items.length;
      const totalItemWidth = itemCount * itemWidth + (itemCount - 1) * itemGap;
      let itemX = sectionX + sectionPaddingX;

      // If items fit, space them evenly across the section width
      if (itemCount > 0) {
        const availableWidth = sectionWidth - 2 * sectionPaddingX;
        const spacing = itemCount === 1
          ? 0
          : (availableWidth - itemWidth) / (itemCount - 1);

        for (let i = 0; i < section.items.length; i++) {
          const item = section.items[i];
          const ix = sectionX + sectionPaddingX + i * spacing;
          const iy = currentY + sectionPaddingTop;
          const iw = item.opts.width || itemWidth;
          const ih = item.opts.height || itemH;

          let elems;
          switch (item.shape) {
            case "rect":
              elems = el.rect(item.id, item.text, ix, iy, iw, ih, item.color, item.opts);
              break;
            case "ellipse":
              elems = el.ellipse(item.id, item.text, ix, iy, iw, ih, item.color, item.opts);
              break;
            case "diamond":
              elems = el.diamond(item.id, item.text, ix, iy, iw + 30, ih + 20, item.color, item.opts);
              break;
          }

          allElements.push(...elems);

          // Register position for arrow routing
          this._elementMap.set(item.id, {
            x: ix, y: iy, w: iw, h: ih,
            centerX: ix + iw / 2,
            centerY: iy + ih / 2,
            bottom: iy + ih,
            top: iy,
            right: ix + iw,
            left: ix,
          });
        }
      }

      currentY += sectionH + sectionGap;
    }

    // ── Arrows ──
    let arrowIdx = 0;
    for (const a of this.arrows) {
      const from = this._elementMap.get(a.fromId);
      const to = this._elementMap.get(a.toId);
      if (!from || !to) {
        console.warn(`Arrow: cannot find element "${a.fromId}" or "${a.toId}"`);
        continue;
      }

      const aid = a.opts.id || `arrow-${arrowIdx++}`;

      // Auto-detect direction
      const dx = Math.abs(from.centerX - to.centerX);
      const dy = Math.abs(from.centerY - to.centerY);

      let sx, sy, points;

      if (dy > dx) {
        // Vertical arrow (top-to-bottom)
        if (from.centerY < to.centerY) {
          sx = from.centerX;
          sy = from.bottom;
          points = [[0, 0], [to.centerX - from.centerX, to.top - from.bottom]];
        } else {
          sx = from.centerX;
          sy = from.top;
          points = [[0, 0], [to.centerX - from.centerX, to.bottom - from.top]];
        }
      } else {
        // Horizontal arrow (left-to-right)
        if (from.centerX < to.centerX) {
          sx = from.right;
          sy = from.centerY;
          points = [[0, 0], [to.left - from.right, to.centerY - from.centerY]];
        } else {
          sx = from.left;
          sy = from.centerY;
          points = [[0, 0], [to.right - from.left, to.centerY - from.centerY]];
        }
      }

      allElements.push(...el.arrow(aid, sx, sy, points, a.color, {
        from: a.fromId,
        to: a.toId,
        strokeStyle: a.opts.style || "solid",
        bidirectional: a.opts.bidirectional || false,
        strokeWidth: a.opts.strokeWidth,
        opacity: a.opts.opacity,
        ...a.opts,
      }));
    }

    // ── Extras ──
    allElements.push(...this.extras);

    return allElements;
  }

  /** Build and return the full Excalidraw scene JSON object. */
  toScene() {
    return {
      type: "excalidraw",
      version: 2,
      source: "https://github.com/TopcoderFullstack/claude_control_obsidian",
      elements: this.build(),
      appState: {
        gridSize: null,
        viewBackgroundColor: this.opts.bgColor || "#ffffff",
      },
      files: {},
    };
  }

  /** Build and return Obsidian .excalidraw.md file content. */
  toObsidianMd(opts = {}) {
    const scene = this.toScene();
    const tags = opts.tags || ["excalidraw"];
    const frontmatter = [
      "---",
      "",
      "excalidraw-plugin: raw",
      `tags: [${tags.join(", ")}]`,
      "",
      "---",
    ].join("\n");

    return `${frontmatter}\n\n# Drawing\n\`\`\`json\n${JSON.stringify(scene, null, 2)}\n\`\`\`\n%%`;
  }
}
