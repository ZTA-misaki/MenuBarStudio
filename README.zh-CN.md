<div align="center">
  <a href="https://zta-misaki.github.io/MenuBarStudio/">
    <img src="docs/assets/readme-banner.jpg" alt="MenuBar Studio 1.4.1 — 让菜单栏，井然有序。一页搞定、实时调节图标间距、原生隐藏图标、五种语言。" width="100%">
  </a>
</div>

<p align="center">
  <a href="https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.1/MenuBar-Studio-1.4.1.dmg"><img src="https://img.shields.io/badge/下载-DMG-6A58EF?style=for-the-badge&logo=apple&logoColor=white" alt="下载 DMG"></a>
  <a href="https://zta-misaki.github.io/MenuBarStudio/"><img src="https://img.shields.io/badge/官网-Live-0F9C8C?style=for-the-badge&logo=googlechrome&logoColor=white" alt="官网"></a>
  <a href="https://github.com/ZTA-misaki/MenuBarStudio/releases/tag/v1.4.1"><img src="https://img.shields.io/badge/Release-1.4.1-B4770F?style=for-the-badge&logo=github&logoColor=white" alt="Release 1.4.1"></a>
</p>

<p align="center">
  <img alt="最新版本" src="https://img.shields.io/github/v/release/ZTA-misaki/MenuBarStudio?style=flat-square&label=release&color=6a58ef">
  <img alt="MIT 许可证" src="https://img.shields.io/badge/license-MIT-0f9c8c?style=flat-square">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-2f3542?style=flat-square&logo=apple&logoColor=white">
  <img alt="Apple Silicon" src="https://img.shields.io/badge/Apple%20Silicon-arm64-2f3542?style=flat-square">
  <img alt="五种语言" src="https://img.shields.io/badge/languages-5-b4770f?style=flat-square">
  <a href="https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.1/MenuBar-Studio-1.4.1.dmg"><img alt="DMG 大小" src="https://img.shields.io/badge/DMG-2.9%20MB-6a58ef?style=flat-square"></a>
</p>

<p align="center"><sub><a href="README.md">English</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="https://zta-misaki.github.io/MenuBarStudio/">官网</a> · <a href="https://github.com/ZTA-misaki/MenuBarStudio/releases/tag/v1.4.1">v1.4.1 发布说明</a></sub></p>

# MenuBar Studio · 菜单栏工坊

**一页搞定。实时调节图标间距。原生隐藏图标。五种语言。**

MenuBar Studio（菜单栏工坊）是一款免费、纯本地的 macOS 菜单栏管理工具，支持 **macOS 14 及以上、Apple Silicon**。拖动一个滑块，真实菜单栏立刻采用新的图标间距；macOS 27 上原生逐项隐藏图标（macOS 14–26 提供实验性的分隔条隐藏）；界面与权限指引支持五种语言。没有模拟预览、没有网络、没有遥测、没有账号。

> **1.4.1 新变化——单页仪表盘。** 无效的「选中边距」滑块和多余的「模拟实时预览」已删除：真实菜单栏就是预览。所有功能放进一页可滚动的仪表盘，权限卡与关于/状态卡也更紧凑。**[1.4.1 更新说明 ↓](#141-新内容)** · **[Release Notes](https://github.com/ZTA-misaki/MenuBarStudio/releases/tag/v1.4.1)**

**快速跳转：** [截图](#截图) · [看 66 秒发布片](#看-66-秒发布片) · [安装](#安装) · [按 macOS 版本授权](#按-macos-版本授权) · [1.4.1 新内容](#141-新内容) · [已验证与待验证](#已验证与待验证) · [文档](#文档)

## 快速了解

- **一页，不用切页。** 图标间距、隐藏（系统项目、扩展组、应用）、权限、语言和紧凑的关于/状态卡都在同一个顺滑滚动的仪表盘里。语言切换与退出固定在顶栏，授权步骤只在需要时原地展开。
- **真实菜单栏就是预览。** 一个 **0–16 pt** 滑块调节第三方图标间距；松手自动应用，也可关闭自动应用。没有模拟菜单栏条、没有示例图标；只重启真正拥有图标的第三方应用。
- **隐藏图标：27 原生逐项，旧系统实验性整段。** macOS 27 可隐藏 **9 个系统项目**、**4 组扩展**或整个应用的图标；**全部显示**或退出即恢复。macOS 14–26 提供**分隔条隐藏（实验性）**：把 ↔ 分隔条左侧的图标整体推出屏幕——整段隐藏、不是逐项，退出即移除。
- **授权指引自动适配系统。** 每次启动都按当前 macOS 显示对应步骤：**14–26 → 辅助功能** · **27.0–27.2 → 设备控制与数据访问** · **27.3+ → 系统与 App 保护覆盖**。未来系统改名时还会显示通用查找提示。
- **纯本地、只读。** 不联网、无遥测、无统计。辅助功能仅用于只读枚举 `AXExtrasMenuBar`，不读取窗口内容或按键；不申请屏幕录制、输入监控或完全磁盘访问。
- **小巧、原生、开源（MIT）。** SwiftUI + AppKit，无第三方依赖，DMG 约 2.9 MB；所有源码、构建与打包脚本都在本仓库。

## 截图

<p align="center">
  <a href="docs/screenshots/dashboard.jpg"><img src="docs/screenshots/highlight-hero.jpg" alt="MenuBar Studio 1.4.1 在 macOS 27.3 上：图标间距 12 pt 已应用到 5 个应用，电池已隐藏，可全部显示" width="100%"></a>
</p>
<p align="center"><sub><b>1.4.1 真机实录 · macOS 27.3</b>——间距 12 pt 已应用到 5 个应用；电池已隐藏。<a href="docs/screenshots/dashboard.jpg">查看完整窗口 →</a></sub></p>

| 图标间距 · 拖动即生效 | 隐藏图标 · 一键隐藏，随时恢复 |
| :---: | :---: |
| <img src="docs/screenshots/highlight-spacing.jpg" alt="图标间距特写：滑块在 12 pt，已应用到 5 个应用、用时 1.5 秒"> | <img src="docs/screenshots/highlight-hide.jpg" alt="隐藏图标特写：电池已隐藏，显示已隐藏 1 项与全部显示按钮"> |
| <sub>0–16 pt · 仅第三方图标；5 个应用、用时 1.5 秒</sub> | <sub>电池已隐藏 · 顶栏、隐藏区、关于卡同步显示</sub> |

<p align="center"><img src="docs/screenshots/highlight-permission.jpg" alt="权限引导特写：macOS 27.3 的三步手动授权步骤原地展开" width="100%"></p>
<p align="center"><sub><b>权限引导，按 macOS 27.3 自动匹配</b>——三步手动授权原地展开；「重新检查」给出带时间的真实反馈。</sub></p>

## 看 66 秒发布片

[![观看 MenuBar Studio 1.4.1 的 66 秒发布片——一页搞定、实时图标间距、原生隐藏图标](docs/assets/promo-cover.jpg)](https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.1/MenuBar-Studio-1.4.1-Release-1080p.mp4)

<sub>▶ **播放 / 下载发布片**——1080p MP4，33 MB，无配音。每个操作都是 1.4.1 在 macOS 27.3 上的真机录屏，并放大到正在使用的控件。间距拖动片段约 2.4× 加速，其余章节原速。没有模拟界面、没有演示动画。</sub>

## 安装

**系统要求：** macOS 14 Sonoma 或更新版本 · Apple Silicon（arm64）· 约 2.9 MB。完整步骤与排错：[docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)。

### 从 Release 安装（推荐）

1. 从 Releases 下载 **[MenuBar-Studio-1.4.1.dmg](https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.1/MenuBar-Studio-1.4.1.dmg)**。
2. 打开 DMG，把 **MenuBar Studio** 拖进 **Applications**。
3. 启动。若 macOS 提示无法验证开发者，右键 App → **打开**——构建为 ad-hoc 签名、**未经公证**——或执行：

   ```bash
   xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"
   ```

4. 按应用内权限卡操作（见[按 macOS 版本授权](#按-macos-版本授权)）。macOS 27 上请从 `/Applications` 运行，避免隐藏时把自身图标也隐藏。
5. 想用 ZIP？[MenuBar-Studio-1.4.1.zip](https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.1/MenuBar-Studio-1.4.1.zip) · [SHA256SUMS.txt](https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.1/SHA256SUMS.txt)（`shasum -a 256 -c SHA256SUMS.txt`）。

> 请只从本仓库 Releases 下载，并核对校验值。Release 为 ad-hoc 签名，未经 Apple 公证。

### 从源码构建

```bash
./Scripts/build.sh     # → dist/MenuBar Studio.app（部署目标 macOS 14.0）
./Scripts/install.sh   # 构建、安装到 /Applications 并启动
```

需要 Xcode Command Line Tools（`xcode-select --install`）。打包 DMG：`./Scripts/package_dmg.sh`（见 [Scripts](Scripts/)）。

## 按 macOS 版本授权

应用启动时检测当前系统，在紧凑权限卡中显示对应指引；点「查看授权步骤」展开三步说明。

| 当前 macOS | 权限位置 | 授权流程 |
| --- | --- | --- |
| **14–26** | 隐私与安全性 → **辅助功能** | 点「打开授权设置…」→ 如出现系统提示，点「打开系统设置」→ 开启「菜单栏工坊」（或 **+** 从 Applications 添加）。 |
| **27.0–27.2** | 隐私与安全性 → **设备控制与数据访问** | 点「打开授权设置…」→ 如出现提示，点「打开系统设置」→ 开启「菜单栏工坊」（或 **+** 从 Applications 添加）。 |
| **27.3+** | 隐私与安全性 → **系统与 App 保护覆盖** | 点「打开授权设置…」→ **+** →「菜单栏工坊」→「覆盖系统保护」（不是「选择 Apps」）→ 确认警告、输入密码并点「修改设置」。 |

回到窗口约 1–2 秒自动识别；若仍未生效，请退出后重新打开。**权限与密码步骤由 macOS 系统弹窗处理——MenuBar Studio 不会看到或保存你的密码。** 未授权时应用以受限的**后备模式**运行（间距可用，图标清单按运行状态估算）。完整步骤与排错：[docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)、[SECURITY.md](SECURITY.md)。

## 1.4.1 新内容

- **单页仪表盘。** 去掉侧栏与页面切换：图标间距、隐藏（系统项目、扩展、应用与添加应用）、权限、语言和紧凑的关于/状态卡都在同一页。权限卡是可折叠步骤的紧凑横幅，「为什么需要辅助功能？」单独折叠。
- **删除模拟预览。** 移除 `MenuBarPreview`（模拟菜单栏条、示例图标与 `6 + spacing * 0.95` 公式）；真实菜单栏本来就是实时的。预览专用标签、「拖动即预览」徽标与本地化键一并删除（现为 256 键 × 5 表）。
- **删除选中边距。** 移除无效滑块；旧 `NSStatusItemSelectionPadding` / `initialPadding` 值在启动时清理。只保留一个 0–16 pt 间距滑块。
- **更紧凑的卡片、新截图与 66 秒发布片。** 隐藏瓦片收紧、关于页改成紧凑状态卡；上面的[截图](#截图)与[真机发布片](#看-66-秒发布片)均基于 1.4.1 重新制作。

**更早的版本：** 1.4.0 把部署目标降至 macOS 14.0，加入三档按系统自动匹配的授权路径，并为 macOS 14–26 引入实验性分隔条隐藏。完整细节见 [CHANGELOG.md](CHANGELOG.md) 与 [docs/VERSIONS.md](docs/VERSIONS.md)。

## 已验证与待验证

在一台 Apple Silicon Mac、**macOS 27.3**、**后备模式**（始终未授予辅助功能）下验证。详细记录与所有缺口见 [docs/TESTING.md](docs/TESTING.md)。

| 范围 | 状态 |
| --- | --- |
| macOS 27.3 单页界面——间距、隐藏/恢复、权限步骤、添加应用、中英切换 | **已在 27.3 真机验证** |
| 构建、`codesign --verify --deep --strict`、59 项路由自检、256 键 × 5 表 | **已验证** |
| macOS 14–26 授权路径、旧系统界面与分隔条隐藏 | **仅路由自检**：在 27.3 上用版本覆盖测试；**尚未在真正的旧 Mac 上实测** |
| 授权后的界面与真实 `AXExtrasMenuBar` 清单 | **待验证**——测试期间从未授予辅助功能 |
| 日 / 韩 / 俄界面布局、实体触控板滚动、旧系统界面 | **待验证**——详见 [docs/TESTING.md](docs/TESTING.md) |

## 注意事项

- **实验性分隔条隐藏（macOS 14–26）。** 打开「隐藏图标 → 分隔条隐藏（实验性）」；开关打开后，↔ 分隔条左侧的图标会被整体推出屏幕。调整范围：先关闭开关，按住 **⌘** 拖动分隔条，再重新打开。退出应用会移除分隔条并恢复所有图标。它不能逐项隐藏，位于分隔条左侧的系统图标也会被隐藏。
- **macOS 更新后无需重装。** 启动时重新探测原生可见性框架；若更新后框架不可用，非 27 系统会回退到分隔条方式，27.x 会说明不可用原因，不会崩溃或卡死。若未来 macOS 改变私有接口或系统设置项名称，仍可能需要更新应用；权限卡内已提供改名后的查找提示。
- **`≪` 折叠。** 图标很多时，大间距可能把图标折叠到 `≪` 后面；调小间距，或在 macOS 27 上先隐藏几个图标。
- **翻译未经过母语审校。** 已通过一致性、占位符与严格零汉字校验。
- **未经公证。** Release 为 ad-hoc 签名；首次启动可能需要右键 →「打开」，或执行上文的 `xattr` 命令。

## 文档

- [架构](docs/ARCHITECTURE.md)——组件、兼容路由、间距与隐藏机制、权限流程
- [测试与验证](docs/TESTING.md)——验证了什么、怎么验证、所有已知缺口
- [故障排查](docs/TROUBLESHOOTING.md)——各 macOS 权限、隐藏、间距与安装
- [贡献指南](CONTRIBUTING.md)——构建、本地化、PR 规则
- [安全](SECURITY.md)——权限、本地数据、漏洞报告
- [更新日志](CHANGELOG.md)——完整版本历史
- [历史版本](docs/VERSIONS.md)——v1.1.0–v1.4.1 的归档构建、说明与链接
- [全部截图](docs/screenshots/) · [官网源码](docs/index.html)

## 参与与安全

欢迎提 Issue 与 Pull Request；提交 PR 前请阅读 [CONTRIBUTING.md](CONTRIBUTING.md)；安全问题请按 [SECURITY.md](SECURITY.md) 私下报告。如果 MenuBar Studio 让你的菜单栏轻松了一点，欢迎点个 ⭐ 或反馈一个 Bug。

## 许可证

[MIT](LICENSE) © 2026 MenuBar Studio contributors. 与 Apple 无关联；macOS 是 Apple Inc. 的商标。
