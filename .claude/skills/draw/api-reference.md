# Excalidraw Builder API Reference

## Diagram Class

```javascript
import { Diagram } from "./excalidraw-builder/index.mjs";

const d = new Diagram("标题", options);
```

### Options (all optional)
| Option | Default | Description |
|--------|---------|-------------|
| `startX` | 50 | 左边距 |
| `startY` | 80 | 顶部边距 |
| `sectionGap` | 30 | 分层间距 |
| `itemGap` | 40 | 元素间距 |
| `itemWidth` | 200 | 默认元素宽度 |
| `itemHeight` | 80 | 默认元素高度 |
| `sectionWidth` | 1100 | 分层总宽度 |
| `titleFontSize` | 36 | 标题字号 |
| `bgColor` | "#ffffff" | 背景色 |

## Section

```javascript
const s = d.section("区域名称", "颜色名", options);
```

### 添加元素
```javascript
s.rect("id", "显示文字", "颜色名", opts);     // 矩形
s.ellipse("id", "显示文字", "颜色名", opts);  // 椭圆
s.diamond("id", "显示文字", "颜色名", opts);  // 菱形
```

### 元素 opts (all optional)
| Option | Description |
|--------|-------------|
| `fontSize` | 字号 (默认 22 rect, 20 ellipse, 16 diamond) |
| `width` | 覆盖宽度 |
| `height` | 覆盖高度 |
| `strokeColor` | 覆盖边框颜色 |
| `backgroundColor` | 覆盖填充颜色 |

## Arrows

```javascript
d.arrow("fromId", "toId", "颜色名", opts);
```

方向自动检测（垂直/水平），绑定自动设置。

### Arrow opts
| Option | Description |
|--------|-------------|
| `style` | "solid" / "dotted" / "dashed" |
| `bidirectional` | true = 双向箭头 |
| `strokeWidth` | 线宽 |
| `opacity` | 透明度 |

## Colors

12 种预设颜色名：
`blue`, `green`, `red`, `orange`, `yellow`, `purple`, `teal`, `pink`, `lime`, `gray`, `dark`, `violet`

每种包含三个色值：stroke（边框）、fill（填充）、light（浅色背景）。

## Output

```javascript
d.toObsidianMd()     // 返回 .excalidraw.md 文件内容字符串
d.toScene()          // 返回 Excalidraw JSON 对象
d.build()            // 返回元素数组
```

## 完整示例

```javascript
import { Diagram } from "./excalidraw-builder/index.mjs";
import { writeFileSync } from "fs";

const d = new Diagram("系统架构");

const ui = d.section("前端", "blue");
ui.rect("app", "React App", "blue");
ui.ellipse("user", "用户", "yellow");

const backend = d.section("后端", "green");
backend.rect("api", "API Server", "green");
backend.diamond("auth", "鉴权", "orange");
backend.rect("db", "PostgreSQL", "gray");

d.arrow("app", "api", "blue");
d.arrow("api", "auth", "orange");
d.arrow("auth", "db", "gray", { style: "dashed" });

writeFileSync("output.excalidraw.md", d.toObsidianMd());
```
