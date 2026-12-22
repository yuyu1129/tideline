# Tideline（潮线）

Obsidian 插件。桌面与 iPad / iPhone 共用同一份代码：桌面按桌面排版，移动端把整页等比缩放到屏宽（UI 与桌面完全一致，不改布局）。

## 版本

- 1.4.0 — 移动端整页等比缩放铺满屏幕；移除 1.3.0 的移动端专属布局；竖屏出横屏提示
- 1.3.1 — 修复空库首次打开时 `knowledgeStorage` 为 undefined 导致整页空白

## 用 BRAT 安装（iPad / iPhone）

1. 设置 → 第三方插件 → 关闭安全模式 → 浏览 → 搜 **BRAT** → 安装并启用
2. 设置 → BRAT：
   - 填 **GitHub Personal Access Token**（仓库是私有的，必须填；权限只要 `Contents: Read`）
3. 命令面板（Cmd/Ctrl + P）→ `BRAT: Add a beta plugin for testing`
4. 输入 `GitHub用户名/tideline`，确认
5. 设置 → 第三方插件 → 启用 **Tideline**

## 更新

改完代码 → 运行 `publish.ps1` 推送 → iPad 上命令面板执行 `BRAT: Check for updates to all beta plugins`，或在 BRAT 列表里对 Tideline 点 Update。

## 文件

- `main.js` / `styles.css` / `manifest.json` — 插件本体（BRAT 需要的三个文件，必须在仓库根目录）
- `data.json` **不要提交** — 那是每台设备自己的窗口状态与计时
