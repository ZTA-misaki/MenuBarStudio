# MenuBar Studio · 菜单栏工坊

[English](README.md) · [简体中文](README.zh-CN.md)

**在线主页：** [zta-misaki.github.io/MenuBarStudio](https://zta-misaki.github.io/MenuBarStudio/) · **GitHub：** [ZTA-misaki/MenuBarStudio](https://github.com/ZTA-misaki/MenuBarStudio)

**轻量的、纯本地的 macOS 菜单栏管理工具：实时预览调节图标间距；macOS 27 支持原生逐项隐藏，旧系统提供实验性的分隔条隐藏。**

![MenuBar Studio — 图标间距页](docs/screenshots/spacing.jpg)

MenuBar Studio（菜单栏工坊）是一个小巧的 SwiftUI + AppKit 工具，支持 **macOS 14 及以上、Apple Silicon**。每次启动都会检测当前 macOS 版本，自动选择该版本可用的授权流程与最佳隐藏实现。

## 亮点

- **授权指引自动适配系统。**
  权限卡跟随当前 macOS：macOS 14–26 → 隐私与安全性 → **辅助功能**（系统提示可用）；macOS 27.0–27.2 → **设备控制与数据访问**（提示可用）；macOS 27.3+ → **系统与 App 保护覆盖**（手动添加、不再弹窗）。未来 macOS 若改名，卡片里还附有通用查找提示。
- **图标间距，实时预览。**
  两个 0–16 pt 滑块调节第三方菜单栏图标的间距与内边距；macOS 14–26 同样写入 `NSStatusItemSpacing` / `NSStatusItemSelectionPadding`，系统自带图标可能要到重新登录后才更新。
- **隐藏图标：27 原生逐项，旧系统实验性整段。**
  macOS 27 可隐藏 9 个系统项目、4 组扩展或整个应用的图标；退出或「全部恢复显示」即恢复。macOS 14–26 提供 **分隔条隐藏（实验性）**：把 ↔ 分隔条展开，将它左侧的图标整体推出屏幕——整段隐藏、不是逐项，退出应用即移除分隔条并恢复。
- **五种语言。**
  简体中文、English、日本語、한국어、Русский；右上角一点即切并自动记住。权限卡在当前 macOS 模式下使用该语言的真实系统设置名称。
- **纯本地，只读。**
  不联网、无遥测；辅助功能仅用于只读枚举 `AXExtrasMenuBar`，不申请屏幕录制、输入监控或完全磁盘访问。旧系统分隔条隐藏无需辅助功能权限。
- **小而顺滑。**
  原生 SwiftUI / AppKit，无第三方依赖；图标间距与隐藏图标页同样流畅。

## 系统要求

- **macOS 14 Sonoma 或更新版本**、**Apple Silicon**——构建目标 `arm64-apple-macos14.0`，已在 macOS 27.3 上测试；Intel、Windows、Linux 不支持。
- **辅助功能**用于自动识别；未授权时为受限后备模式。旧系统分隔条隐藏不需要辅助功能。
- 从源码构建需要 **Xcode Command Line Tools**。

## 安装

**从 Release 安装。** 在本仓库 **Releases** 下载最新 **DMG**（v1.4.0），打开后把 `MenuBar Studio.app` 拖进 `/Applications`。另有 **zip** 与 `SHA256SUMS.txt` 校验值。Release 为 ad-hoc 签名、**未经公证**：首次启动请右键 App →「打开」（或执行 `xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"`）。macOS 27 上请从 `/Applications` 运行，避免隐藏生效时把自身图标一并隐藏。

**从源码构建。**

```bash
./Scripts/build.sh     # → dist/MenuBar Studio.app（部署目标 macOS 14.0）
./Scripts/install.sh   # 构建、安装到 /Applications 并启动
```

## 首次使用

应用启动时检测系统版本，在权限卡上显示对应的 3 步指引（卡片会标明当前识别到的版本）：

| 当前 macOS | 权限位置 | 授权流程 |
| --- | --- | --- |
| **14–26** | 隐私与安全性 → **辅助功能** | 点「打开授权设置…」→ 如出现系统提示，点「打开系统设置」→ 打开「菜单栏工坊」开关；若未列出，点「+」从 Applications 添加。 |
| **27.0–27.2** | 隐私与安全性 → **设备控制与数据访问** | 点「打开授权设置…」→ 如出现提示，点「打开系统设置」→ 打开「菜单栏工坊」开关；若未列出，点「+」从 Applications 添加。 |
| **27.3+** | 隐私与安全性 → **系统与 App 保护覆盖** | 点「打开授权设置…」→「+」→ 选「菜单栏工坊」→ 点「覆盖系统保护」（不是「选择 Apps」）→ 确认警告、输入密码并点「修改设置」。 |

回到窗口约 1–2 秒自动识别；若仍未生效，请退出并重新打开本应用。macOS 27.3+ 不再弹旧提示；27.2 及更早版本会先调用系统授权提示再打开对应设置页。未授权时使用受限**后备模式**（间距可用，应用列表按运行状态推测）。详细步骤与排错见 [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)。

## 语言

界面支持简体中文、English、日本語、한국어、Русский；右上角地球控件随时切换并记住。权限卡按当前 macOS 模式使用各语言的真实设置项名称。见[五语对比图](docs/screenshots/languages.png)。

![English、日本語、한국어、Русский 权限卡](docs/screenshots/permission-card-languages.png)

## 注意事项

- **旧系统尚未在真机上实测。** 1.4.0 以 macOS 14.0 为部署目标；三档授权路由、能力回退、旧系统界面与分隔条开关已在 27.3 上通过 `--os-override` QA 开关验证；旧系统的真实系统提示、间距生效与分隔条隐藏仍需在真正的 macOS 14–26 设备上验证。
- **实验性分隔条隐藏（macOS 14–26）。** 打开「隐藏图标」→「分隔条隐藏（实验性）」；打开开关，↔ 分隔条左侧的图标会被整体推出屏幕。调整范围：先关闭开关，按住 ⌘ 拖动菜单栏上的 ↔ 分隔条，再重新打开。关闭开关、点「全部恢复显示」或退出应用即可恢复；退出时移除分隔条。不能逐项选择，位于分隔条左侧的系统图标也会被隐藏。
- **macOS 更新后无需重装。** 启动时重新探测原生可见性框架与系统版本：若系统更新后框架不可用，旧系统会回退到分隔条方式，27.x 会显示不可用说明与原因，不会崩溃或卡死；授权卡片也会按新系统版本切换指引。若未来 macOS 改变私有接口或系统设置项名称，仍可能需要更新应用；卡片内已提供改名后的查找提示。
- **`≪` 折叠。** 图标很多时，大间距可能把图标折叠到 `≪` 后；调小间距（macOS 27 上也可先隐藏几个图标）。
- **翻译未经过母语审校。** 已通过一致性、占位符与 no-Chinese-label 严格校验。

## 1.4.0 更新

- **兼容 macOS 14+ 与自动路由。** 部署目标降至 macOS 14.0；`SystemCompatibility` 自动选择辅助功能（14–26）、设备控制与数据访问（27.0–27.2）或系统与 App 保护覆盖（27.3+）指引；隐藏则按运行时探测选择原生接口、实验性分隔条或不可用说明；系统更新后无需重装。
- **旧系统隐藏（实验性）。** macOS 14–26 使用有界宽度（≤ 4000 pt）的展开分隔条 `NSStatusItem`；无需私有 API、无需辅助功能；关闭开关、「全部恢复显示」或退出即恢复。
- **兼容界面与文档。** About 页新增兼容模式横幅与能力状态；间距 / 隐藏 / 权限说明随系统变化；新增 40 个文案键（累计 259 键）；`Scripts/check_compatibility.swift` 提供 59 项路由自检；Pages 与版本归档同步更新。

## 文档

- [架构](docs/ARCHITECTURE.md)——组件、兼容路由、间距与隐藏机制、权限流程
- [测试与验证](docs/TESTING.md)——已验证行为、数据与已知缺口
- [故障排查](docs/TROUBLESHOOTING.md)——各 macOS 权限、隐藏、间距与安装
- [贡献指南](CONTRIBUTING.md)——构建、本地化、PR 规则
- [安全](SECURITY.md)——权限、本地数据、漏洞报告
- [更新日志](CHANGELOG.md)——版本历史
- [历史版本](docs/VERSIONS.md)——v1.1.0–v1.4.0 的归档构建、说明与链接
- [全部截图](docs/screenshots/)

## 许可证

[MIT](LICENSE) © 2026 MenuBar Studio contributors. 与 Apple 无关联；macOS 是 Apple Inc. 的商标。
