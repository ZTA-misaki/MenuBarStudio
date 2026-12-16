# 菜单栏工坊 · MenuBar Studio

[English](README.md) · [简体中文](README.zh-CN.md)

**一款原生 macOS 27 菜单栏管理工具：实时调节图标间距，收起不需要的菜单栏项目。**

![菜单栏工坊 — 图标间距页](docs/screenshots/spacing.jpg)

菜单栏工坊（MenuBar Studio）是一个本地优先的小工具，只专注两件事：

- **图标间距** — 两个 0–16 pt 的滑块分别调节第三方菜单栏图标之间的空隙与选中区域的留白，拖动时实时预览。松开滑块后会写入系统偏好，并重启真正拥有菜单栏图标的第三方应用，让 macOS 采用新的间距。
- **隐藏图标** — 可以隐藏 9 个系统自带项目、4 组系统组件，或某个第三方应用的全部菜单栏图标。点击「全部显示」或退出应用即可恢复。

应用使用 SwiftUI + AppKit 编写，没有第三方依赖，不发起网络请求，也不收集任何分析数据。项目以 [MIT 许可证](LICENSE) 开源。

> **版本 1.1.0。** 界面目前仅提供简体中文。完整变更见 [CHANGELOG.md](CHANGELOG.md)。

## 1.1.0 新变化

1.1.0 的重点是让应用不再只适用于开发它的那一台 Mac：它不再内置应用名单，也不再假设这台 Mac 上装了什么。

- **按本机实时识别。** 授予辅助功能权限后，新的 `MenuBarInventory` 会读取每个运行中应用的公开 `AXExtrasMenuBar`，弄清*这台* Mac 上真正拥有菜单栏项目的应用：一个应用可以有多个图标（按应用计数），应用也可能运行在 `/Applications` 之外，还有可能遇到没有 Bundle ID 的进程。
- **隐藏前的安全检查。** 如果当前状态无法被安全地表达成允许列表——例如菜单栏工坊自身不在 `/Applications`、有可见应用运行在 `/Applications` 之外、位于 `/Applications` 之外的应用菜单栏读不到，或存在无法识别归属的菜单栏项目——应用会暂停隐藏，而不是冒险把你想保留的图标一起隐藏。界面会说明原因，并在情况变化后自动重试。
- **更可靠的间距重启。** 只重启真正拥有菜单栏项目的第三方应用，每个应用只重启一次，并并行执行。重启前，应用会短暂等待（`/Applications` 内的应用 300 ms，之外的应用 1.4 秒），确认 launchd 或父应用是否已经把它重新拉起，避免启动重复副本；苹果的天气与输入法菜单代理不会被重启。失败会如实报告，不会假装成功。
- **首次启动的辅助功能卡片。** 两个页面都会显示，提供系统授权弹窗、「重新检查」按钮和打开系统设置的快捷方式。权限变化约 1.5 秒内即可被检测到，无需重启应用。

未授予辅助功能时，应用仍可在**受限的后备模式**下使用，详见[首次启动的辅助功能权限](#首次启动的辅助功能权限)。

## 功能

### 图标间距

- 两个独立滑块，范围均为 **0–16 pt**：「图标间距」对应 `NSStatusItemSpacing`，「选中边距」对应 `NSStatusItemSelectionPadding`。
- **拖动即预览，松开即应用。** 拖动时预览条与数值同步变化；松开滑块后立即应用（一轮完整操作约 1–2 秒；最终构建对 4 个应用实测 1.5 秒）。关闭「自动应用」后改为手动点击「立即应用」。
- **恢复初始值** — 回到应用首次运行时的间距与边距。
- **选择参与应用。** 「随间距重启的应用」会列出当前正在运行、且真正拥有菜单栏项目的第三方应用；有多个图标的应用会显示数量（`×N`），但一次调节仍然只重启它一次。点击某个应用即可将其排除。
- **只重启真正的拥有者。** 苹果系统图标的间距由系统固定；天气与输入法菜单由系统托管，不会随调节自动重启。

### 隐藏图标

- **9 个系统项目**，通过 macOS 27 的系统项目 ID 精准隐藏：电池、蓝牙、时钟、显示器、键盘、声音、Wi‑Fi、屏幕镜像、控制中心。
- **4 组系统组件**，按 Bundle 隐藏：天气、输入法菜单、其他控制中心项目（专注模式、正在播放等）、旧版系统菜单项（时间机器、VPN 等）。
- **第三方应用**来自实时清单，也可以通过「添加其他应用…」从所有正在运行的应用中搜索添加。隐藏按应用生效：同一应用的全部图标会一起消失。
- **立即生效，一键恢复。** 开关点下即生效；「全部显示」恢复全部图标。隐藏设置跨启动保留，重新打开应用后约 0.65 秒会按上次的设置重新隐藏。
- **退出即恢复。** 隐藏限制只在菜单栏工坊运行期间保持；退出应用就会释放，不常驻后台守护进程。

### 识别、安全与恢复

- **清单摘要。** 授权辅助功能后，「隐藏图标」页会显示例如 `已识别 N 个应用 · M 个菜单栏图标`；应用卡片会显示 `运行中 · N 个图标`，间距标签会显示 `×N`。
- **已知应用缓存。** 应用会在本地记住菜单栏拥有者（Bundle ID）与图标数量，避免应用在重启的瞬间从候选列表里消失。授权辅助功能后，正在运行、可读取、但已不再发布任何菜单栏项目的过期条目会被清理。
- **Applications 之外的保护。** 在 macOS 27 上，即使某个应用的 Bundle 在允许列表中，只要它运行在系统允许的位置之外，菜单栏图标仍会被强制隐藏。授权辅助功能后，应用会发现这种可见应用并暂停隐藏、给出说明；如果你明确把它设为隐藏，则允许隐藏。
- **如实报告失败。** 如果某个应用无法自动重启，间距页会说明有几个应用未能重启，并提示手动重新打开或在下次调节时重试。
- **菜单栏图标。** 应用常驻一个滑杆图标：左键显示 / 收起主窗口，右键提供「打开菜单栏工坊」「恢复全部隐藏图标」（隐藏生效时）与「退出菜单栏工坊」。

## 截图

以下截图均为简体中文界面，拍摄于 macOS 27.3。`spacing.jpg`、`about.jpg` 与 `hide-permission.jpg` 为 1.1.0 界面；`hide.jpg` 与菜单栏对比条为较早的 1.0.x 截图。其中 `hide.jpg` 展示的是旧版应用列表界面，不含 1.1.0 新增的辅助功能卡片与每应用图标数量（详见[首次启动的辅助功能权限](#首次启动的辅助功能权限)）。

**首次启动：隐藏图标页上的辅助功能授权卡片（1.1.0）**

![隐藏图标页上的辅助功能授权卡片](docs/screenshots/hide-permission.jpg)

**「隐藏图标」页**——较早的 1.0.x 截图，展示应用列表；1.1.0 增加了权限卡片与每应用图标数量：

![隐藏图标页](docs/screenshots/hide.jpg)

**「关于」页（1.1.0）**

![关于页](docs/screenshots/about.jpg)

**真实菜单栏 — 隐藏按应用与按系统项目生效**（电池、时钟、输入法菜单与 State 的图标被隐藏，其余图标与菜单栏工坊自身的图标保留）：

![隐藏前后对比](docs/screenshots/menubar-hide-compare.png)

**真实菜单栏在 0、3、6 pt 下的效果**（同一组图标、同一布局；较早的截图）：

![0、3、6 pt 的间距对比](docs/screenshots/menubar-spacing-compare.png)

**间距较大时的折叠。** 测试机上约有 14 个可见图标：0–6 pt 时全部图标可见，从 7 pt 起 macOS 开始用 `≪` 收起图标，但每一档的布局仍然不同：

![6、7、16 pt 的折叠指示](docs/screenshots/menubar-overflow.png)

> 部分截图中出现的蓝色 / 紫色隐私指示器是 macOS 在录屏或屏幕共享时自行绘制的，不是菜单栏工坊的内容。折叠阈值取决于你实际有多少个图标，并不是固定值。

## 系统要求

- **macOS 27** — 在 macOS 27.3 上测试。隐藏功能依赖 macOS 27 的菜单栏可见性机制，不支持 macOS 26 及更早版本。
- **Apple 芯片（arm64）** — 构建目标为 `arm64-apple-macos27.0`；当前构建脚本不支持 Intel Mac。
- **辅助功能权限** — 用于完整的自动识别与安全检查（见下文）。未授权时，间距与隐藏仍可在受限的后备模式下使用。
- **从源码构建时**：macOS 27、Apple 芯片、Xcode Command Line Tools（使用 Swift 6.4.4 与 Apple clang 21 测试）。不需要 Xcode 工程，也不需要任何第三方包。

不支持 Windows 与 Linux。

## 安装

### 从 Release 安装

预编译的应用会发布在本仓库的 **Releases** 页面。Release 由本仓库源码构建，使用 ad-hoc 签名，**未经公证（notarized）**——请像对待其他未经公证的开源二进制一样谨慎。

1. 下载最新的 Release 压缩包并解压。
2. 把 **MenuBar Studio.app** 拖进 `/Applications`。请从 `/Applications` 运行：隐藏生效时 macOS 27 会强制隐藏位于其他位置的应用，而菜单栏工坊在自身不在 `/Applications` 时会暂停隐藏。
3. 打开应用。首次启动时 macOS 可能提示无法验证开发者：右键（Control 键点按）应用 → **打开**，再确认。若下载文件带有隔离属性，也可以执行：

   ```bash
   xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"
   ```

4. 菜单栏会出现滑杆图标，主窗口随即打开。接下来请阅读[首次启动的辅助功能权限](#首次启动的辅助功能权限)。

请只从本仓库下载 Release 产物。从源码构建的方法见[从源码构建](#从源码构建)。

### 从源码构建

```bash
# macOS 27 + Xcode Command Line Tools，Apple 芯片
./Scripts/build.sh        # 生成 dist/MenuBar Studio.app
./Scripts/install.sh      # 构建、退出正在运行的旧实例、安装到 /Applications 并启动
```

前置条件、产物与图标重新生成见[从源码构建](#从源码构建)。

## 首次启动的辅助功能权限

菜单栏工坊 1.1.0 通过 macOS 的「辅助功能」向每个运行中的应用询问其**附加菜单栏**（`AXExtrasMenuBar`）——也就是该应用发布的菜单栏项目列表。这是 Ice、Thaw 等菜单栏管理器同样使用的公开 API，也是在任意 Mac 上弄清"到底是谁拥有这些菜单栏图标"的唯一公开途径。

**读取了什么：** 只读取每个运行中应用的 `AXExtrasMenuBar` 及其子项数量。当该属性不存在时，应用会检查目标应用是否提供辅助功能角色（`AXRole`），用来区分"没有菜单栏"与"拒绝辅助功能"。菜单栏工坊不会读取窗口内容、按键、屏幕内容或剪贴板。该权限仅以只读方式使用。

**为什么需要：** 用来列出这台 Mac 上真正拥有菜单栏项目的应用、统计每个应用的图标数量、在调节间距时只重启真正的拥有者，以及在隐藏可能波及你不想隐藏的图标时发现风险。

**如何授权：** 首次启动时，「图标间距」与「隐藏图标」两页都会显示一张琥珀色卡片——`开启「辅助功能」权限，自动识别这台 Mac 上的全部菜单栏应用`（带「推荐」标记）——其中提供三个按钮：

- **授权辅助功能…** — 弹出系统授权框（`AXIsProcessTrustedWithOptions`）。
- **重新检查** — 立即重新检查授权状态。
- **打开系统设置** — 打开 `系统设置 → 隐私与安全性 → 辅助功能`。

在列表中启用 **MenuBar Studio / 菜单栏工坊**。如果列表中没有它，可在系统设置里用 **+** 按钮添加 `/Applications/MenuBar Studio.app`。在简体中文的 macOS 27.3 界面上，这个列表可能显示为 **系统与 App 保护覆盖**，说明文字为允许应用"控制整台 Mac 和所有 App"。授权后**无需重启应用**：1.5 秒一次的检查会发现权限变化，随即扫描清单并刷新两个页面。若之后撤销权限，应用会在约 1.5 秒内退回后备模式。「隐藏图标」页上的同一张卡片见[截图](#截图)（`docs/screenshots/hide-permission.jpg`）。

**重新构建或替换应用后：** 构建使用 ad-hoc 签名，macOS 按 ad-hoc 代码要求识别应用。从源码重新构建，或在旧副本上安装新的 Release 后，macOS 可能把它当作另一个应用，辅助功能开关可能显示为关闭——更新后请在系统设置中重新启用菜单栏工坊（如有重复的旧条目，用 **−** 按钮删除）。

**不授予辅助功能（受限的后备模式）：** 应用会用通用启发式推测候选应用——正在运行、位于 `/Applications` 或 `~/Applications`、声明了 `LSUIElement` 或采用 accessory 激活策略的第三方应用。这里没有任何硬编码的应用名单。这种推测可能不完整，也可能把没有可见图标的背景应用算进来（例如测试机上的 Mos）。间距与隐藏仍然可用，但是：

- 应用无法确认哪些应用真正拥有图标，可能重启了非拥有者，或漏掉某个拥有者；
- 针对**无法识别归属的项目、位于 `/Applications` 之外的可见应用、读不到菜单栏的外部应用**的安全检查，**只有授予辅助功能后才会运行**。后备模式下只检查菜单栏工坊自身是否位于 `/Applications`。因此，位于 `/Applications` 之外的应用可能被 macOS 在无提示的情况下强制隐藏。

如果你希望获得跨应用的安全保证，请授予辅助功能权限。如果你不想授权，请把菜单栏应用都放在 `/Applications`，并先用少量图标试用间距与隐藏。

## 工作原理

- **间距**：通过 `CFPreferences` 写入当前主机的全局偏好 `NSStatusItemSpacing` 与 `NSStatusItemSelectionPadding`（ByHost 域，等价于 `defaults -currentHost write -globalDomain …`）。AppKit 在创建状态项时读取这两个值，因此运行中的应用需要重启才能采用新间距。菜单栏工坊并行地向参与重启的第三方拥有者发送 `SIGTERM` 并等待其退出。随后短暂等待——`/Applications` 内的应用 300 ms，之外的应用 1.4 秒——看 launchd 或父应用是否已把它重新拉起；若已拉起就不再启动新副本。否则用 `open -g -a` 重新拉起（失败时回退到 `open -g -b <bundle-id>`），之后等待新 PID 出现，再留出 700 ms 让状态项重建，最后报告成功数量与耗时。每个 Bundle ID 无论有多少个图标，都只重启一次。
- **隐藏**：使用 macOS 27 的菜单栏可见性限制——即评估模式（assessment mode）背后的机制——由私有框架 `MenuBarClientCore.framework` 提供（`MBAssessmentModeConfiguration` / `MBAssessmentModeAssertion`），在 `VisibilityShim.m` 中于运行时动态加载。菜单栏工坊传入的系统项目 ID 是 `0..<64` 去掉被隐藏项；Bundle 允许列表包含所有运行中的应用、自身、手动固定的应用、当前候选项与已知系统组件，再去掉被隐藏的 Bundle。断言（assertion）只在应用运行期间保持；点击「全部显示」或退出应用即释放。
- **安全**：每次激活限制前都会重新评估阻塞项。只要存在阻塞项，应用会释放已有断言、保持所有图标可见、显示 `隐藏暂未生效 · N 项待处理` 与具体原因，并在隐藏选择、运行应用、清单或权限变化时重新评估。详见[兼容性与限制](#兼容性与限制)与 [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#hiding-is-paused-hidden-not-in-effect)。
- **后备模式**：只使用 `NSWorkspace.runningApplications`、各应用的 `Info.plist` 与激活策略，绝不查询固定的应用名单。

更完整的说明——数据模型、清单扫描流程、线程与超时、持久化键，以及负间距的排查过程——见 [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)。

## 兼容性与限制

菜单栏工坊有意保持克制：只支持一个系统版本、一种架构、只做两件事。安装前请先了解以下限制。

- **仅支持 macOS 27 与 Apple 芯片。** 在 Apple 芯片的 macOS 27.3 上测试过；没有 Intel 构建，也不支持更早的 macOS。
- **私有、未公开的 API。** 隐藏依赖 `MenuBarClientCore.framework` 与数字形式的 `MBSystemItemIdentifier` ID。Apple 可能在未来的 macOS 中修改或移除它们。框架在运行时加载；如果它或预期的类 / 方法不存在，隐藏会提示 `当前 macOS 版本不支持菜单栏可见性接口（需要 macOS 27）` 而不是崩溃，间距功能仍然可用。系统项目 ID 的含义也可能在未来版本中变化。
- **未经公证、ad-hoc 签名、无法上架 App Store。** 应用仅供本地使用而做 ad-hoc 签名；下载后首次启动可能需要上述 Gatekeeper 步骤。由于采用 ad-hoc 签名，替换或重新构建应用后可能需要重新启用辅助功能（见[首次启动的辅助功能权限](#首次启动的辅助功能权限)）。没有安装包、更新检查器或自动更新。
- **界面目前仅提供简体中文。** 源码注释为英文，尚未接入本地化框架。
- **隐藏按应用生效，而非按单个图标。** 同一应用的全部图标会一起隐藏；9 个系统项目与 4 组系统组件可以分别选择。界面上的 `N 项` 统计的是所选条目数，不是图标数。
- **隐藏只在菜单栏工坊运行时保持。** 没有后台代理；退出应用会恢复全部图标与系统行为。下次启动时会按保存的设置重新隐藏。
- **隐藏的系统副作用。** 限制生效期间，点击时钟里的「通知中心」以及麦克风 / 相机指示器可能受影响，这是 macOS 的行为。隐藏「时钟」本身也会让日期时间消失。退出菜单栏工坊后都会恢复。
- **间距只作用于第三方图标。** macOS 27 起，Wi‑Fi、电池、控制中心、时钟等系统图标的间距由系统固定；天气与输入法菜单由系统托管且不会被重启，因此它们的间距保持在最近一次启动时的值。滑块范围为 **0–16 pt**，不提供负值（原因见下）。
- **负间距不是漏做的功能。** 在 macOS 27 上，负的 `NSStatusItemSpacing` 对固定宽度、纯图片的状态项有效，但对真实应用使用的变宽状态项会被钳制为 0；真实应用上 `-8 pt` 与 `0 pt` 逐像素一致。滑块在 1.0.1 收窄为 0–16，启动时会把遗留的越界值写回有效范围。细节与测量数据见 [docs/TESTING.md](docs/TESTING.md#2-negative-spacing-investigation)。
- **间距较大时会出现折叠。** 图标较多时，过大的间距会让 macOS 用 `≪` 收起部分图标。测试机约有 14 个可见图标时，0–6 pt 全部可见，7 pt 起开始折叠。阈值取决于你的图标数量与布局；减小间距或先隐藏几个图标即可。
- **调节间距会重启应用。** 重启可能让菜单栏短暂闪烁，或让应用重新初始化（例如 VPN 客户端）。如果这会影响你，可以在「随间距重启的应用」里排除该应用，或关闭「自动应用」。
- **位于 `/Applications` 之外的应用需要留意。** 授权辅助功能后，位于 `/Applications` 之外的可见应用（包括 `~/Applications` 以及 `Application Support` 里的辅助程序）会让隐藏暂停并给出说明：把它移到 `/Applications` 后重新打开、退出它，或明确把它设为隐藏。菜单栏工坊自身必须从 `/Applications` 运行。位于 `/Applications` 之外、且已被你明确设为隐藏的应用是允许的。如果某个应用的菜单栏读不到（拒绝辅助功能或超时）并且它位于 `/Applications` 之外，隐藏同样会暂停。
- **有些应用无法被清单识别。** 拒绝辅助功能的应用不会出现在实时清单的"菜单栏拥有者"里；可以用「添加其他应用…」手动添加。它的图标数量未知，而且如果它运行在 `/Applications` 之外，会触发隐藏阻塞。
- **并未在所有 Mac 上验证。** 清单与安全逻辑面向任意 Mac 设计，并用模拟的清单快照验证过；但构建机没有给应用授予辅助功能（需要用户手动打开系统开关），所以真实的 `AXExtrasMenuBar` 扫描未能端到端运行。后备模式以及全部间距、隐藏、重启行为都在 macOS 27.3 上实测过。具体测过什么、没测什么见[验证摘要](#验证摘要)与 [docs/TESTING.md](docs/TESTING.md)。本说明不声称在所有 Mac 上结果都相同。
- **没有自动化测试或 CI。** 验证依靠手动执行；[docs/TESTING.md](docs/TESTING.md) 记录了检查清单与证据。

## 隐私

菜单栏工坊从设计上就是纯本地工具。

- **不联网。** 没有网络相关代码，没有遥测、分析、崩溃上报或更新检查；应用不携带任何网络 entitlement。
- **不申请屏幕录制、输入监控或完全磁盘访问。** 辅助功能是应用唯一申请的权限，且只以只读方式读取其他应用的 `AXExtrasMenuBar`、图标数量，并检查目标应用是否提供辅助功能角色。应用不会读取窗口内容、按键、屏幕内容或剪贴板。
- **数据都留在这台 Mac 上。** 菜单栏清单不会上传或共享。设置保存在本应用的 `UserDefaults`（`com.zta.MenuBarStudio`）中：隐藏的系统 ID 与 Bundle ID、间距排除项、固定的应用、`autoApply`、初始间距值，以及缓存的 Bundle ID 与各应用图标数量；不保存菜单栏项目的标题。应用还会写入两个宿主级间距偏好，并由 AppKit 保存窗口位置。
- **释放控制。** 退出应用会使隐藏断言失效，恢复全部被隐藏的图标；「全部显示」无需退出也能达到同样效果。
- **会调用的外部程序。** 只有 `/usr/bin/open`（用于重新拉起应用），以及向被重启应用发送的 `SIGTERM` / `SIGKILL`。点击对应按钮时会打开系统设置。没有后台守护进程。
- **自行审查。** 代码量不大且没有第三方依赖，`Sources/` 就是完整实现。安全说明见 [SECURITY.md](SECURITY.md)，清除本地数据的方法见 [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#restore-defaults-and-uninstall)。

## 验证摘要

验证环境为一台运行 macOS 27.3 的 Apple 芯片 Mac，菜单栏约有 14 个可见项目（包括 Stats、State 这类多图标应用），且当时**未授予辅助功能**（后备模式）。摘要如下：

- **通过真实界面完成 0 → 16 间距扫描。** 17 档全部在约 1.1 秒内应用到 3 个第三方拥有者，没有失败（该扫描在加入最终的重启等待窗口之前完成；最终构建用 4 个参与应用实测约 1.5 秒）。在宽 3024 px 的截图中，固定文字 `RAM` 标签的左边界每一档都向左移动，从 0 pt 时的 x = 1946 px 到 16 pt 时的 1833 px：每一档都产生了不同的真实布局。0–6 pt 全部图标可见；7 pt 起出现 `≪`（阈值取决于图标数量）。
- **负间距测试。** 固定宽度、纯图片的状态项在 −20 到 +32 pt 间线性响应（−8 / 0 / +4 对应中心距 28 / 44 / 52 px）；真实应用使用的变宽文字状态项测得 92 / 92 / 100 px：负值被钳制为 0。这就是滑块从 0 开始的原因。
- **合成测试应用 `Aurora Probe.app`**（LSUIElement、位于 `/Applications`、创建 3 个 `NSStatusItem`，测完已删除）：后备模式把它列为一个应用；一次间距重启后 PID 改变而 3 个图标都还在；把它与 Stats 一起隐藏后 3 个图标全部消失；之后调节间距时隐藏状态仍然保持。
- **模拟清单（仅测试用的构建，未发布，测完已删除）。** 用固定快照模拟 Stats = 7、State = 2、Clash = 1、一个位于 `/Applications` 之外且有 3 个图标的模拟应用，以及可选的 1 个无法识别归属的图标：验证了数量与摘要文字、非拥有者（Mos）被排除在间距重启之外、间距应用到 3 个拥有者、`隐藏暂未生效` 的琥珀色阻塞状态与原因文案，以及把外部应用本身设为隐藏后隐藏可以继续。
- **实时隐藏与重启（后备模式）。** 隐藏系统项目、组合隐藏、多图标应用、手动添加的应用、退出后恢复、重新打开后重新应用、间距恢复初始值、菜单栏图标行为——见 [docs/TESTING.md](docs/TESTING.md#5-live-hide-reveal-and-restart-behaviour)。
- **未做实时验证的部分：** 针对真实第三方应用的 `AXExtrasMenuBar` 枚举。构建机没有授予辅助功能（需要用户手动打开系统开关），因此扫描的聚合与安全逻辑是用上面的模拟快照验证的，而非真实清单。AX 扫描沿用 Ice / Thaw 使用的公开 API，并处理超时与被拒绝的应用；授予权限后建议逐项确认的内容见 [docs/TESTING.md](docs/TESTING.md#6-accessibility-inventory-path-what-is-and-is-not-verified)。

完整证据、数据表、模拟方法、可重复的手动检查清单与清理命令见 **[docs/TESTING.md](docs/TESTING.md)**。测试结束后，测试机已恢复为 0 / 0 间距、全部图标可见，测试应用与模拟构建均已移除。

## 故障排查

常见问题与解决办法见 [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)（英文），要点如下：

- **应用没有被识别 / 一直显示权限卡片** → 用卡片上的按钮授予辅助功能；macOS 27.3 上列表可能位于 `系统与 App 保护覆盖`。如果某个应用缺失或拒绝辅助功能，用「添加其他应用…」手动添加。
- **`隐藏暂未生效 · N 项待处理`** → 查看横幅下方的具体原因。通常是某个应用运行在 `/Applications` 之外：把它移到 `/Applications` 后重新打开、退出它，或把它设为隐藏。情况变化后应用会自动重试。
- **出现 `≪`** → 减小间距，或先隐藏几个图标。
- **间距看起来没有变化** → 系统图标不会改变；天气与输入法菜单不会被重启；请确认参与应用没有被排除、自动应用已开启（或点击「立即应用」），并在后备模式下确认它们运行于 `/Applications`。
- **提示"无法验证开发者"** → 右键应用 → 打开，或清除隔离属性（见[安装](#安装)）。
- **想要重置或卸载** → 退出应用，再删除设置与两个宿主级间距偏好；命令见 [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#restore-defaults-and-uninstall)。

## 从源码构建

**前置条件：** macOS 27、Apple 芯片、Xcode Command Line Tools（`xcode-select --install`）。构建会用到 `xcrun clang`、`swiftc`、`codesign` 与 `PlistBuddy`，不涉及 Xcode 工程文件或包管理器。已用 Swift 6.4.4 与 Apple clang 21 测试。

```bash
# 在仓库根目录执行
./Scripts/build.sh        # 编译 shim 与 Swift 源码，组装应用并做 ad-hoc 签名
./Scripts/install.sh      # 构建、退出正在运行的旧实例、复制到 /Applications 并启动
```

- `Scripts/build.sh` 先用 `clang -fobjc-arc -O2` 编译 `Sources/Services/VisibilityShim.m`，再用 `swiftc -swift-version 5 -O -target arm64-apple-macos27.0` 编译 `Sources/**/*.swift`，从 `Resources/Info.plist` 与 `Resources/Icon/` 组装出 `dist/MenuBar Studio.app`，最后做 ad-hoc 签名（`codesign --sign -`）。它不做公证。
- 产物：`dist/MenuBar Studio.app`（以及你自己在本地生成的 zip / 安装说明）。`dist/` 与 `.build/` 都在 `.gitignore` 中；**不要提交构建产物**——二进制文件应放在 GitHub Releases。
- Bundle ID 为 `com.zta.MenuBarStudio`，产品名为 `MenuBar Studio`，显示名为 `菜单栏工坊`。

**重新生成应用图标。** 图标由 `tools/generate_icon.py` 程序化绘制（SDF 形状 + 渐变），详见 [tools/README.md](tools/README.md)。需要 Python 3.9+、`numpy`（≥ 1.24）、`Pillow`（≥ 10），以及 macOS 自带的 `iconutil` 来生成 `.icns`：

```bash
python3 tools/generate_icon.py --proof   # 写入 Resources/Icon/* 与 tools/icon-proof.png
./Scripts/build.sh                      # 重新构建，让应用包使用新图标
```

脚本是确定性的，不下载任何内容。另支持 `--only-master`、`--skip-icns` 与 `--out`。

## 项目结构

```
MenuBarStudio/
├── Sources/
│   ├── main.swift / AppDelegate.swift     # 入口、窗口、菜单栏图标、应用菜单
│   ├── Models/
│   │   ├── AppModel.swift                 # @MainActor 状态：间距、隐藏、清单、持久化
│   │   └── SystemItem.swift               # 9 个系统项目 ID + 4 组系统组件
│   ├── Services/
│   │   ├── AccessibilityPermission.swift  # 辅助功能信任检查 / 授权弹窗 / 系统设置 URL
│   │   ├── HostPreferences.swift          # 两个宿主级间距偏好的 CFPreferences 读写
│   │   ├── MenuBarAppDetector.swift       # 从清单得到候选；后备启发式
│   │   ├── MenuBarInventory.swift         # 并行 AXExtrasMenuBar 扫描与安全元数据
│   │   ├── SpacingService.swift           # 写入偏好并重启参与应用
│   │   ├── VisibilityService.swift        # 隐藏断言的申请与释放
│   │   ├── VisibilityShim.h/.m            # 通往 MenuBarClientCore 的 Objective-C 桥接
│   │   └── Shell.swift                    # /usr/bin/open 小工具
│   └── Views/
│       ├── RootView.swift / Theme.swift / Components.swift
│       ├── SpacingPage.swift              # 滑块、实时预览、参与应用、应用状态
│       ├── HidePage.swift                 # 系统项目、系统组件、应用、选择弹层
│       ├── AccessibilityCard.swift        # 首次启动的权限卡片
│       └── AboutPage.swift                # 版本、工作原理、实时状态
├── Resources/
│   ├── Info.plist                         # 最低 macOS 27.0、Bundle ID、辅助功能用途说明
│   └── Icon/                              # AppIcon.icns、1024/512 PNG、iconset
├── Scripts/build.sh / install.sh          # 构建与本地安装；dist/ 不提交
├── tools/generate_icon.py, README.md      # 程序化图标生成脚本与说明
├── docs/
│   ├── ARCHITECTURE.md                    # 设计、清单流程、阻塞项、持久化
│   ├── TESTING.md                         # 证据、手动检查清单、局限、清理
│   ├── TROUBLESHOOTING.md                 # 常见问题、恢复默认值、卸载
│   └── screenshots/                       # README 引用的截图
├── .github/                               # Issue 表单与 PR 模板
├── CHANGELOG.md · CONTRIBUTING.md · SECURITY.md · LICENSE
├── README.md · README.zh-CN.md
```

## 参与贡献

欢迎贡献——开发环境、代码约定、手动测试清单与 Bug 报告要求见 [CONTRIBUTING.md](CONTRIBUTING.md)。要点：

- Bug 与功能建议请使用 Issue 模板；安全问题请按 [SECURITY.md](SECURITY.md) 私下报告。
- 请保持应用无第三方依赖、不联网、纯本地。改动隐藏、辅助功能清单或应用重启逻辑时，需要在已授权与后备两种模式下手动测试；项目没有 CI 替你完成这些检查。
- 同步更新 [CHANGELOG.md](CHANGELOG.md) 与受影响的文档。不要提交 `dist/`、`.build/` 或 zip 产物。
- 参与贡献即表示你同意以 MIT 许可证授权你的贡献。请在所有项目空间中保持尊重与建设性。

## 许可证

[MIT](LICENSE) © 2026 MenuBar Studio contributors。

菜单栏工坊是独立项目，与 Apple 无关联。macOS 是 Apple Inc. 的商标。文档中提到的其他应用名称（如 Stats、State、Clash Verge、iStat Menus、Ice、Thaw、Mos、Little Snitch）仅用于标识第三方软件，商标归各自所有者。
