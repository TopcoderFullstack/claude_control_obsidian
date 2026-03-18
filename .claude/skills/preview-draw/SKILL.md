---
name: preview-draw
description: Preview an Excalidraw drawing from Obsidian vault in the browser via Playwright. Use when the user wants to see how a generated diagram looks.
argument-hint: "[filename]"
disable-model-invocation: false
allowed-tools: Bash, Read, Grep, Glob
---

# Preview Excalidraw Drawing

在浏览器中预览 Obsidian vault 中的 Excalidraw 图表，截图返回给用户。

## 执行步骤

### 1. 定位文件
- 如果 `$ARGUMENTS` 指定了文件名，在 vault 的 Excalidraw 目录中查找
- 如果未指定，找到最近修改的 `.excalidraw.md` 文件：
  ```bash
  find <vault>/Excalidraw -name "*.excalidraw.md" -type f | xargs ls -t | head -1
  ```

### 2. 提取元素 JSON
- 读取文件，用正则提取 ```json 代码块
- 解析获取 elements 数组
- 写入 `/tmp/excalidraw-elements.json`

### 3. 启动临时 HTTP 服务器
```bash
node -e "require('http').createServer((req,res)=>{res.setHeader('Content-Type','application/json');res.setHeader('Access-Control-Allow-Origin','*');res.end(require('fs').readFileSync('/tmp/excalidraw-elements.json'))}).listen(9876)" &
```

### 4. Playwright 加载预览
- 导航到 excalidraw.com
- 在页面中 `fetch('http://localhost:9876')` 获取元素
- 写入 `localStorage.setItem('excalidraw', JSON.stringify(elements))`
- 刷新页面，等待 3 秒渲染
- 截图展示

### 5. 清理
```bash
kill $(lsof -ti:9876) 2>/dev/null
rm -f /tmp/excalidraw-elements.json
```
