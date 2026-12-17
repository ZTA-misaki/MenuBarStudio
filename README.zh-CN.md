# MenuBar Studio · 菜单栏工坊

[English](README.md) · [简体中文](README.zh-CN.md)

**在线主页：** [zta-misaki.github.io/MenuBarStudio](https://zta-misaki.github.io/MenuBarStudio/) · **GitHub：** [ZTA-misaki/MenuBarStudio](https://github.com/ZTA-misaki/MenuBarStudio)

**轻量的 macOS 27 菜单栏管理工具：实时预览调节图标间距，隐藏不需要的菜单栏项目。**

![MenuBar Studio — 图标间距页](docs/screenshots/spacing.jpg)

MenuBar Studio（菜单栏工坊）是一个纯本地、小巧的 SwiftUI + AppKit 工具，面向 macOS 27。

## 亮点

- **图标间距，实时预览。**
  两个 0–16 pt 滑块分别调节第三方菜单栏图标之间的间距与内边距。拖动时预览即时更新；松手即应用，并且只重启真正拥有菜单栏项目的第三方应用。
- **隐藏图标，随时恢复。**
  可隐藏 9 个系统内置项目、4 组系统扩展项，或某个第三方应用的全部菜单栏图标。「全部显示」或退出应用都会恢复一切；没有后台守护进程。
- **五种语言。**
  简体中文、English、日本語、한국어、Русский——右上角切换并自动保存。权限指引使用各语言真实的 macOS 27.3 系统标签，非中文卡片不含中文标签。
- **纯本地、只读。**
  不联网、无遥测、无分析。辅助功能只用于只读 `AXExtrasMenuBar`；不申请屏幕录制、输入监控或完全磁盘访问。
- **小而顺滑。**
  原生 SwiftUI/AppKit，无第三方依赖；「图标间距」页的滚动和「隐藏图标」页一样流畅。

## 系统要求

- **macOS 27**（在 27.3 上测试）与 **Apple 芯片**——不支持 Intel Mac、Windows 或 Linux。
- 完整自动识别需要**辅助功能**；未授权时间距与隐藏仍可在受限后备模式下使用。
- 从源码构建需要 **Xcode Command Line Tools**。

## 安装

**从 Release 安装。** 在本仓库的 **Releases** 页面下载最新 **DMG**，打开后把 `MenuBar Studio.app` 拖入 `/Applications`。也提供 **zip** 作为备选；校验和见 `SHA256SUMS.txt`。Release 使用 ad-hoc 签名、**未经公证**：首次启动请右键应用 →「打开」（或运行 `xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"`）。请从 `/Applications` 运行。

**从源码构建。**

```bash
./Scripts/build.sh     # → dist/MenuBar Studio.app
./Scripts/install.sh   # 构建、安装到 /Applications 并启动
```

## 首次使用

MenuBar Studio 只读使用辅助功能，按应用归组并统计菜单栏项目。macOS 27.3 不再弹出授权提示：点卡片上的 **打开授权设置…**，按 **3 步**操作——在 **系统与 App 保护覆盖** 点 **+**，选 **菜单栏工坊**，再选 **覆盖系统保护**（不是「选择 Apps」）。完整说明收在默认折叠的 **为什么需要辅助功能？** 里。

未授权时应用运行在**受限后备模式**：间距与隐藏仍可用，应用列表按运行状态推测。详细步骤与常见陷阱见 [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)。

## 语言

界面提供简体中文、English、日本語、한국어、Русский。随时用右上角的地球控件切换，选择会保存。权限标签使用各语言真实的 macOS 27.3 名称。见[五种语言对比图](docs/screenshots/languages.png)。

![English、日本語、한국어、Русский 的权限卡片](docs/screenshots/permission-card-languages.png)

## 注意事项

- **后备模式。**
  未授予辅助功能时应用列表是推测的；构建机的权限始终未授予，真实 `AXExtrasMenuBar` 清单尚未验证。
- **`≪` 溢出。**
  图标较多时，大间距可能把部分项目折进 `≪`；请调小间距或隐藏几个图标。
- **选「覆盖系统保护」，不是「选择 Apps」。**
  有限访问不够；选错请用 **−** 移除后重新添加。
- **私有 API。**
  隐藏仅支持 macOS 27，未来系统版本可能失效。退出应用会恢复全部图标。
- **翻译未经母语者审校。**
  只检查了一致性与「非中文界面不含中文标签」规则，未由母语者逐条审校。

## 1.3.1 新变化

- **DMG 安装包。**
  打开 DMG，把 `MenuBar Studio.app` 拖入「应用程序」；zip 仍作为备选。`Scripts/package_dmg.sh` 负责生成 DMG（UDZO、HFS+）。
- **来自 1.3.0：**
  紧凑的 3 步权限卡片与默认折叠的 **为什么需要辅助功能？** 说明（约 311 px，原约 516 px）；「图标间距」滚动顺滑（约 8.3 ms/帧，与「隐藏图标」相当）。翻译表 219 个键。

## 文档

- [架构](docs/ARCHITECTURE.md)——组件、间距与隐藏机制、权限流程、滚动性能
- [测试与验证](docs/TESTING.md)——已验证内容、数据与已知空白
- [故障排查](docs/TROUBLESHOOTING.md)——权限、隐藏、间距与安装问题
- [贡献指南](CONTRIBUTING.md)——构建、本地化与 PR 规则
- [安全策略](SECURITY.md)——权限、本地数据与漏洞报告
- [更新日志](CHANGELOG.md)——版本历史
- [历史版本](docs/VERSIONS.md)——v1.1.0–v1.3.0 的归档构建、说明与链接
- [全部截图](docs/screenshots/)

## 许可

[MIT](LICENSE) © 2026 MenuBar Studio contributors。与 Apple 无关联；macOS 是 Apple Inc. 的商标。
