# Miso

[简体中文](README.md) · [English](README.en.md)

一个原生的 macOS SwiftUI 工具：浏览已安装的应用，将自定义 `.icns` 文件设为应用在 Finder 中的图标 —— 全程不修改 app bundle 本体。

## 功能

- 扫描 `/Applications` 与 `~/Applications` 中的应用并以列表展示
- 一键将选中的 `.icns` 设置为目标应用的 Finder 图标
- 图标库：收藏常用 `.icns`，方便快速套用
- 一键还原应用的原始图标
- 应用前 / 应用后的动画过渡预览
- 内置入口，跳转到 macosicons.com 寻找图标

## 系统要求

- macOS 14+
- Swift 6.0（仅在自行构建时需要）

## 运行

```bash
swift run Miso
```

## 构建独立 App

```bash
chmod +x Scripts/build-app.sh
bash Scripts/build-app.sh          # debug（默认）
bash Scripts/build-app.sh release  # release
open dist/Miso.app
```

## 发布流程

GitHub Actions (`.github/workflows/release.yml`) 在推送 `v*` tag 或手动触发时：

1. 构建 release app bundle
2. 打包为 `dist/Miso.zip`
3. 上传 artifact 并创建 GitHub Release

发布命令：`git tag v1.x.x && git push --tags`

## 说明

- 图标替换使用 `NSWorkspace.setIcon`，仅写入 Finder 的自定义图标元数据，不会改动目标 app 的 `Contents/Resources/`。
- 如果 macOS 拒绝写入，请将目标 app 移动到可写位置或调整权限后重试。
- 使用「还原原始图标」可清除自定义 Finder 图标。
- 项目未启用 App Sandbox（`NSWorkspace.setIcon` 需要 bundle 写权限）。
