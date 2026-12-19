/* MenuBar Studio landing page — tiny bilingual switch (no dependencies). */
(() => {
  const dict = {
    zh: {
      "meta.desc": "MenuBar Studio 是一款轻量、纯本地的 macOS 14+ 菜单栏工具：自动识别系统版本并匹配授权指引，实时调节图标间距；macOS 27 逐项隐藏图标，旧系统提供实验性分隔条隐藏。所有功能集中在一页仪表盘，五种语言，免费开源（MIT）。",
      "skip": "跳到主内容",
      "nav.features": "功能",
      "nav.preview": "界面",
      "nav.film": "视频",
      "nav.install": "安装",
      "nav.versions": "版本",
      "nav.faq": "说明",
      "nav.github": "GitHub 项目",
      "nav.download": "下载 DMG",
      "hero.badge": "v1.4.1 · macOS 14+ · Apple Silicon · 开源 MIT",
      "hero.title": "让菜单栏，<br><span class=\"grad\">井然有序。</span>",
      "hero.lead": "MenuBar Studio 是一款轻量、纯本地的 macOS 14+ 菜单栏工具，所有功能集中在一页仪表盘。启动时自动识别系统版本并匹配授权指引：拖动滑块，真实菜单栏立即采用新间距；macOS 27 逐项隐藏图标，旧系统提供实验性的分隔条隐藏。五种语言，无网络、无遥测。",
      "hero.download": "下载 DMG",
      "hero.github": "GitHub 项目",
      "hero.release": "v1.4.1 新变化：单页仪表盘、更紧凑的权限与状态卡",
      "hero.docs": "安装与授权指引",
      "hero.film": "▶ 66 秒真机实录",
      "hero.stat1": "间距可调",
      "hero.stat2": "界面语言",
      "hero.stat3": "网络请求",
      "hero.shotAlt": "MenuBar Studio 亮点特写：图标间距调到 12 pt 并已应用到 5 个应用，同时隐藏了电池，可随时全部显示",
      "hero.tag1": "拖动即生效",
      "hero.tag2": "一键隐藏 · 全部显示",
      "features.title": "小而顺滑，只做该做的事。",
      "features.lead": "一个原生小工具，把菜单栏整理得恰到好处。自动适配 macOS 14–27 的授权流程与可用功能；没有账号、没有订阅、没有后台守护进程。",
      "f1.t": "实时生效",
      "f1.d": "拖动滑块，真实菜单栏即时采用新间距；松手自动应用，只重启真正拥有图标的第三方应用。",
      "f2.t": "隐藏图标",
      "f2.d": "macOS 27 可逐项隐藏 9 个系统项目、4 组扩展或整个应用的图标；macOS 14–26 提供实验性的分隔条隐藏（整段、非逐项）。「全部显示」或退出即恢复。",
      "f3.t": "五种语言",
      "f3.d": "简体中文、English、日本語、한국어、Русский；右上角一点即切，自动记住。",
      "f4.t": "纯本地，只读",
      "f4.d": "不联网、无遥测；辅助功能仅用于只读识别菜单栏项目，不读取窗口内容与按键。",
      "f5.t": "单页仪表盘",
      "f5.d": "图标间距、隐藏图标、权限引导与关于状态集中在同一页；没有侧栏，也没有页面切换。",
      "f6.t": "开源 MIT",
      "f6.d": "源码、构建与 DMG 打包脚本都在 GitHub，可自行审计、修改和构建。",
      "gallery.title": "每个细节，都看得见。",
      "gallery.lead": "放大三个真正的亮点：间距即改即生效、一键隐藏并随时恢复、按当前 macOS 自动匹配授权指引。",
      "g1.cap": "图标间距 · 12 pt 已应用到 5 个应用",
      "g1.alt": "图标间距特写：滑块调到 12 pt，真实菜单栏已生效，状态显示已应用到 5 个应用、用时 1.5 秒",
      "g2.cap": "隐藏图标 · 一键隐藏，随时全部显示",
      "g2.alt": "隐藏图标特写：电池已隐藏，顶栏与隐藏分区显示已隐藏 1 项，旁边是全部显示按钮",
      "g3.cap": "权限引导 · 按当前 macOS 自动匹配三步指引",
      "g3.alt": "权限引导特写：macOS 27.3 自动匹配的三步手动授权指引，含打开授权设置、重新检查和收起步骤",
      "install.title": "三步，和凌乱的菜单栏说再见。",
      "install.lead": "需要 macOS 14 及以上（Apple Silicon）。下载、拖入、按卡片指引授权即可；隐藏图标在 macOS 27 上逐项可用，旧系统提供实验性的分隔条隐藏。",
      "install.verify": "真机验证环境：macOS 27.3 / Apple Silicon / 后备模式（未授予辅助功能）。旧系统 14–26 与授权后界面尚未实测。",
      "install.verifyLink": "查看验证范围 →",
      "film.title": "66 秒，看它真的跑起来。",
      "film.lead": "不是模拟演示，也不是后期动画：全片是 1.4.1 在 macOS 27.3 上的真机录制。拖动滑块，真实菜单栏的图标真的松开；点一下，电池与时钟真的消失、再恢复；权限步骤与五种语言逐一切换。",
      "film.f1": "真机录屏 · 无模拟界面",
      "film.f2": "动态演示放大到对应控件",
      "film.f3": "拖动片段约 2.4× 加速，其余原速",
      "film.f4": "66 秒 · 1080p · 无配音",
      "film.watch": "观看 66 秒发布片",
      "film.notes": "1.4.1 更新说明",
      "film.alt": "MenuBar Studio 1.4.1 发布片封面：所有功能，一页搞定。",
      "s1.t": "下载并打开 DMG",
      "s1.d": "下载 2.9 MB 的 DMG 安装包，双击打开。",
      "s2.t": "拖进「应用程序」",
      "s2.d": "把 MenuBar Studio.app 拖入 Applications。首次启动若提示无法验证，请右键 App →「打开」（ad-hoc 签名，未公证）。",
      "s3.t": "完成系统授权（自动匹配系统）",
      "s3.d": "点「查看授权步骤」展开按系统匹配的 3 步：27.3+ 在「系统与 App 保护覆盖」手动添加；27.0–27.2 在「设备控制与数据访问」允许；macOS 14–26 在「辅助功能」中开启。密码只在 macOS 系统弹窗内输入，应用不会看到或保存。",
      "install.download": "下载 DMG",
      "install.github": "GitHub 项目",
      "install.release": "Release 说明与全部附件 ↗",
      "install.meta": "macOS 14+ · Apple Silicon · MIT License · 2.9 MB",
      "cta.title": "喜欢这个小工具？",
      "cta.desc": "在 GitHub 上查看源码、提交反馈，或把它推荐给朋友。",
      "cta.button": "在 GitHub 查看项目",
      "faq.title": "先把边界说清楚。",
      "faq.lead": "关于系统兼容、权限、安装、恢复与验证范围的实话，一次说清。",
      "faq.q1": "支持哪些 Mac 和 macOS？",
      "faq.a1": "macOS 14 Sonoma 或更新版本 + Apple Silicon；Intel 不支持。1.4.1 在 macOS 27.3 上真机验证；macOS 14–26 的旧系统分支只用版本覆盖做了路由自检，尚未在真机上实测。",
      "faq.q2": "验证到了什么程度？",
      "faq.a2": "1.4.1 的真机验证在 macOS 27.3、未授予辅助功能的后备模式下完成：授权后的界面、真实菜单栏清单、旧系统与分隔条隐藏仍待真机实测。我们把这些限制写在 README 与 docs/TESTING.md 里，而不是假装都已经验证。",
      "faq.q3": "我的菜单栏数据会被上传吗？需要什么权限？",
      "faq.a3": "不会。应用无网络、无遥测、无账号；辅助功能仅用于只读识别菜单栏项目，不读取窗口内容或按键，也不申请屏幕录制、输入监控或完全磁盘访问。权限与密码步骤由 macOS 系统弹窗处理，应用不会看到或保存你的密码。未授权时进入后备模式：间距仍可用，图标清单按运行状态估算；旧系统分隔条隐藏无需辅助功能。",
      "faq.q4": "第一次打开提示「无法验证开发者」怎么办？",
      "faq.a4": "Releases 中的 App 为 ad-hoc 签名、未经 Apple 公证。首次打开若被拦截，右键 App →「打开」，或执行 xattr -dr com.apple.quarantine \"/Applications/MenuBar Studio.app\"。请只从本仓库 Releases 下载，并用 SHA256SUMS.txt 核对校验值。",
      "faq.q5": "为什么调了间距，有些图标没反应？",
      "faq.a5": "间距滑块只作用第三方应用图标，系统图标由 macOS 固定。应用会自动重启拥有图标的第三方应用；旧系统上部分图标可能要重新登录才更新。图标很多时，大间距可能触发 ≪ 折叠——调小间距，或在 macOS 27 上先隐藏几个图标。",
      "faq.q6": "隐藏图标后怎么恢复？旧系统也能逐项隐藏吗？",
      "faq.a6": "macOS 27 支持原生逐项隐藏（9 个系统项目、4 组扩展或整个应用），「全部显示」或退出即恢复。macOS 14–26 提供实验性的分隔条隐藏：整段隐藏、不能逐项；退出或关闭开关即移除分隔条并恢复。按住 ⌘ 拖动分隔条可调整范围。",
      "faq.q7": "为什么 1.4.1 去掉了模拟预览和「选中边距」？",
      "faq.a7": "真实菜单栏本来就是即时预览；模拟条只是重复，还曾挡住权限卡点击。选中边距在 macOS 27.3 上不生效，留着只会让人困惑。1.4.1 删除了两者、清理旧偏好，并把所有功能收进一页仪表盘。",
      "faq.q8": "遇到问题，去哪里反馈？",
      "faq.a8": "到 GitHub Issues 报告 Bug 或提建议；安全问题请按 SECURITY.md 私下报告。历史版本、校验值与 Release Notes 都在 Releases。",
      "faq.more": "阅读完整验证记录 docs/TESTING.md →",
      "versions.title": "从 1.1.0 到 1.4.1。",
      "versions.lead": "每个历史版本都已归档到 GitHub Releases，可下载 DMG、zip 与校验值。v1.4.1 是单页仪表盘新版，删除了无效的「选中边距」与实时预览；旧版本仅作对比与回退，建议使用最新版。",
      "versions.col2": "内容",
      "versions.col3": "下载",
      "versions.latest": "最新",
      "v131.desc": "DMG 安装包：App + Applications 快捷方式 + 安装说明",
      "v130.desc": "权限卡精简、滚动修复、文档精简",
      "v122.desc": "非中文权限卡完全本地化，真实系统名称",
      "v121.desc": "修复权限卡真实鼠标点击被拦截",
      "v120.desc": "五种语言、右上角常驻语言切换器",
      "v111.desc": "macOS 27.3 手动授权流程与带时间反馈",
      "v110.desc": "首个版本：菜单栏清单、间距与隐藏",
      "versions.note": "更早的 1.0.0 / 1.0.1 是尚未入库的本地原型，没有保留构建；Git 历史自 1.1.0 开始。macOS 14–26 的旧系统隐藏为实验性的分隔条方式；1.4.1 为当前推荐版本（Latest）。",
      "footer.tagline": "让菜单栏，井然有序。",
      "footer.note": "纯本地运行 · 无网络 · 无遥测 · 开源 MIT · 兼容 macOS 14+",
      "footer.col1": "项目",
      "footer.col2": "文档",
      "footer.col3": "下载",
      "footer.repo": "GitHub 仓库",
      "footer.versions": "版本历史",
      "footer.changelog": "更新日志",
      "footer.issues": "问题反馈",
      "footer.release": "最新 Release",
      "footer.screenshots": "全部截图",
      "footer.faq": "常见问题",
      "footer.film": "66 秒发布片",
      "footer.updated": "网站更新：2026-12-20",
      "aria.nav": "主导航",
      "aria.lang": "界面语言",
      "aria.jump": "页面导航",
      "film.posterAria": "观看 66 秒真机实录发布片",
      "footer.disclaimer": "与 Apple 无关联；macOS 是 Apple Inc. 的商标。",
      "footer.top": "回到顶部 ↑",
      "compat.label": "自动识别 macOS 版本，切换授权指引与隐藏方式",
      "compat.c1.flow": "系统与 App 保护覆盖 · 手动添加",
      "compat.c1.note": "原生逐项隐藏",
      "compat.c2.flow": "设备控制与数据访问 · 系统提示 + 开关",
      "compat.c2.note": "原生逐项隐藏",
      "compat.c3.flow": "辅助功能 · 系统提示 + 开关",
      "compat.c3.note": "实验性分隔条隐藏（整段）",
      "compat.foot": "每次启动重新检测；macOS 更新后无需重装。",
      "v141.desc": "单页仪表盘 · 删除选中边距与实时预览 · 紧凑权限卡与关于卡",
      "v140.desc": "多页 UI（含无效选中边距与模拟预览）· macOS 14+ · 三档授权 · 旧系统实验性隐藏"
    },
    en: {
      "meta.desc": "MenuBar Studio is a lightweight, fully local menu bar utility for macOS 14 and later: detects your macOS version for the permission guide, adjusts icon spacing live, hides icons per-item on macOS 27 with an experimental separator hide on older systems. Every control on one dashboard, five languages, free and open source (MIT).",
      "skip": "Skip to content",
      "nav.features": "Features",
      "nav.preview": "Preview",
      "nav.film": "Film",
      "nav.install": "Install",
      "nav.versions": "Versions",
      "nav.faq": "FAQ",
      "nav.github": "GitHub",
      "nav.download": "Download DMG",
      "hero.badge": "v1.4.1 · macOS 14+ · Apple Silicon · Open-source MIT",
      "hero.title": "Your menu bar,<br><span class=\"grad\">in perfect order.</span>",
      "hero.lead": "MenuBar Studio is a lightweight, fully local menu bar utility for macOS 14 and later, with every control on one dashboard. At launch it detects your macOS version and matches the permission guide: drag the slider and the real menu bar adopts the spacing right away; per-item hiding on macOS 27, and an experimental separator hide on older systems. Five languages, no network, no telemetry.",
      "hero.download": "Download DMG",
      "hero.github": "GitHub project",
      "hero.release": "New in 1.4.1: one page, tighter permission & status cards",
      "hero.docs": "Setup & permission guide",
      "hero.film": "▶ 66-second real-screen film",
      "hero.stat1": "spacing range",
      "hero.stat2": "interface languages",
      "hero.stat3": "network requests",
      "hero.shotAlt": "MenuBar Studio highlight close-up: icon spacing set to 12 pt and applied to 5 apps, with Battery hidden and one-click restore",
      "hero.tag1": "Drag → live",
      "hero.tag2": "Hide · restore in one click",
      "features.title": "Small, smooth, and focused.",
      "features.lead": "A native little utility that puts your menu bar in order. It adapts to the permission flow and capabilities of macOS 14–27. No account, no subscription, no background daemon.",
      "f1.t": "Live in the menu bar",
      "f1.d": "Drag the slider and the real menu bar adopts the new spacing; release to apply, and only third-party apps that actually own icons are relaunched.",
      "f2.t": "Hide icons",
      "f2.d": "On macOS 27, hide 9 built-in items, 4 extension groups, or every icon from an app; macOS 14–26 offer an experimental separator hide (section-based, not per-item). “Show All” or quitting restores everything.",
      "f3.t": "Five languages",
      "f3.d": "简体中文, English, 日本語, 한국어, Русский — switch from the top-right corner anytime; your choice is remembered.",
      "f4.t": "Local & read-only",
      "f4.d": "No network, no telemetry. Accessibility is used only for read-only menu bar discovery — never window contents or keystrokes.",
      "f5.t": "One-page dashboard",
      "f5.d": "Icon spacing, hiding, permissions and about/status live on a single page — no sidebar, no page switching.",
      "f6.t": "Open source, MIT",
      "f6.d": "Source, build scripts and the DMG packager live on GitHub — audit, tweak, and build it yourself.",
      "gallery.title": "Every detail, considered.",
      "gallery.lead": "Zoomed in on three real highlights: spacing that takes effect instantly, one-click hiding with instant restore, and a permission guide matched to your macOS.",
      "g1.cap": "Icon spacing · 12 pt applied to 5 apps",
      "g1.alt": "Icon spacing close-up: slider at 12 pt with the real menu bar applied — 5 apps, 1.5 s",
      "g2.cap": "Hide icons · one click, restore anytime",
      "g2.alt": "Hide icons close-up: Battery hidden, with the header and hide section showing one hidden item and the Show All button",
      "g3.cap": "Permission guide · matched to your macOS",
      "g3.alt": "Permission guide close-up: macOS 27.3-matched three-step manual override guide with Open Permission Settings, Re-check and Hide steps",
      "install.title": "Three steps to a calmer menu bar.",
      "install.lead": "Requires macOS 14 or later (Apple Silicon). Download, drag, and follow the card's permission guide; per-item hiding is available on macOS 27, while older systems offer an experimental separator hide.",
      "install.verify": "Live test environment: macOS 27.3 / Apple Silicon / fallback mode (Accessibility was never granted). Older macOS 14–26 and the granted-Accessibility UI are still untested.",
      "install.verifyLink": "See the verification scope →",
      "film.title": "66 seconds. Watch it actually run.",
      "film.lead": "No mock UI, no motion graphics: the whole film is a real capture of 1.4.1 on macOS 27.3. Drag the slider and real menu bar icons actually loosen; hide Battery and Clock, then restore them with one click; open the permission steps and switch through all five languages.",
      "film.f1": "Real screen capture — no simulated UI",
      "film.f2": "Each interaction zoomed to the control it changes",
      "film.f3": "Drag segment ≈2.4× faster; everything else real time",
      "film.f4": "66 s · 1080p · no voice-over",
      "film.watch": "Watch the 66 s film",
      "film.notes": "1.4.1 release notes",
      "film.alt": "MenuBar Studio 1.4.1 release-film cover — every feature, on one page.",
      "s1.t": "Download & open the DMG",
      "s1.d": "Get the 2.9 MB DMG installer and open it.",
      "s2.t": "Drag to Applications",
      "s2.d": "Drag MenuBar Studio.app into Applications. If macOS warns it can’t be verified on first launch, right-click the app → Open (ad-hoc signed, not notarized).",
      "s3.t": "Complete the system permission (version-aware)",
      "s3.d": "Click “Show permission steps” to expand the 3 steps matched to your macOS: 27.3+ adds the app under “System & App Protection Override”; 27.0–27.2 allows it in “Device Control and Data Access”; macOS 14–26 uses “Accessibility”. Your password is entered only in macOS’s own dialog — the app never sees or stores it.",
      "install.download": "Download DMG",
      "install.github": "GitHub project",
      "install.release": "Release notes & all assets ↗",
      "install.meta": "macOS 14+ · Apple Silicon · MIT License · 2.9 MB",
      "cta.title": "Like this little tool?",
      "cta.desc": "Browse the source on GitHub, open an issue, or share it with a friend.",
      "cta.button": "View on GitHub",
      "faq.title": "The honest answers, up front.",
      "faq.lead": "Straight answers on compatibility, permissions, installation, restore — and exactly what has not been verified yet.",
      "faq.q1": "Which Macs and macOS versions are supported?",
      "faq.a1": "macOS 14 Sonoma or later on Apple Silicon; Intel is not supported. 1.4.1 is verified on macOS 27.3; the macOS 14–26 legacy branch has only been routing-tested through version overrides on 27.3 — not yet on real older Macs.",
      "faq.q2": "How much has actually been verified?",
      "faq.a2": "Live verification of 1.4.1 ran on macOS 27.3 in fallback mode (Accessibility was never granted): the granted-Accessibility UI, the live menu bar inventory, older systems and the separator hide still need a real-device pass. These limits are stated in the README and docs/TESTING.md instead of pretending everything is verified.",
      "faq.q3": "Is my menu bar data uploaded? What permissions are needed?",
      "faq.a3": "No. No network, telemetry or account. Accessibility is used only to read menu bar items — never window contents or keystrokes — and the app requests no Screen Recording, Input Monitoring or Full Disk Access. Permission and password prompts are handled by macOS; the app never sees or stores your password. Without the grant it runs in a fallback mode: spacing still works and the icon list is estimated. The legacy separator hide needs no Accessibility permission.",
      "faq.q4": "Why does macOS say it can't verify the developer?",
      "faq.a4": "Apps in Releases are ad-hoc signed and not notarized. If the first launch is blocked, right-click the app → Open, or run xattr -dr com.apple.quarantine \"/Applications/MenuBar Studio.app\". Download only from this repository's Releases and check SHA256SUMS.txt.",
      "faq.q5": "I changed the spacing, but some icons didn't move?",
      "faq.a5": "The slider only affects third-party app icons; system icons are fixed by macOS. The app restarts third-party apps that own icons; on older systems some icons may only update after a re-login. With many icons, large spacing can fold items into ≪ — lower the spacing, or hide a few icons on macOS 27.",
      "faq.q6": "How do I restore hidden icons? Can older systems hide items individually?",
      "faq.a6": "macOS 27 supports native per-item hiding (9 built-in items, 4 extension groups, or a whole app); Show All or quitting restores everything. macOS 14–26 offers an experimental separator hide — section-based, not per-item — and quitting or toggling it off removes the separator and restores icons. Hold ⌘ and drag the separator to move the boundary.",
      "faq.q7": "Why did 1.4.1 remove the mock preview and Selection Padding?",
      "faq.a7": "The real menu bar already updates live; the mock strip was redundant and once blocked clicks on the permission card. Selection Padding had no effect on macOS 27.3 and only confused things. 1.4.1 removes both, cleans up old preferences, and brings everything onto one dashboard page.",
      "faq.q8": "Where do I report a problem?",
      "faq.a8": "Open an issue on GitHub Issues; report security problems privately as described in SECURITY.md. Past releases, checksums and release notes live under Releases.",
      "faq.more": "Read the full verification log in docs/TESTING.md →",
      "versions.title": "From 1.1.0 to 1.4.1.",
      "versions.lead": "Every past build is archived on GitHub Releases with a DMG, zip and checksums. v1.4.1 is the single-page dashboard refresh, removing the ineffective Selection Padding slider and the mock preview; older versions are for reference or rollback — use the latest.",
      "versions.col2": "Highlights",
      "versions.col3": "Download",
      "versions.latest": "Latest",
      "v131.desc": "DMG installer: app + Applications shortcut + setup notes",
      "v130.desc": "Compact card, scroll fix, slimmer docs",
      "v122.desc": "Fully localised permission guide with real system labels",
      "v121.desc": "Fixed real mouse clicks on the permission card",
      "v120.desc": "Five languages, persistent top-right switcher",
      "v111.desc": "Manual macOS 27.3 permission flow & timestamped feedback",
      "v110.desc": "First release: menu bar inventory, spacing & hiding",
      "versions.note": "The earlier 1.0.0 / 1.0.1 were local prototypes never committed, and no builds were kept; git history starts at 1.1.0. Legacy hiding on macOS 14–26 is an experimental separator method; 1.4.1 is the current recommended (Latest) version.",
      "footer.tagline": "Your menu bar, in perfect order.",
      "footer.note": "Fully local · no network · no telemetry · open source (MIT) · macOS 14+",
      "footer.col1": "Project",
      "footer.col2": "Docs",
      "footer.col3": "Download",
      "footer.repo": "GitHub repository",
      "footer.versions": "Version history",
      "footer.changelog": "Changelog",
      "footer.issues": "Issues",
      "footer.release": "Latest release",
      "footer.screenshots": "All screenshots",
      "footer.faq": "FAQ",
      "footer.film": "66 s release film",
      "footer.updated": "Site updated: 2026-12-20",
      "aria.nav": "Main navigation",
      "aria.lang": "Interface language",
      "aria.jump": "Page sections",
      "film.posterAria": "Watch the 66-second real-screen release film",
      "footer.disclaimer": "Not affiliated with Apple; macOS is a trademark of Apple Inc.",
      "footer.top": "Back to top ↑",
      "compat.label": "Detects your macOS version and selects the permission guide and hiding method",
      "compat.c1.flow": "System & App Protection Override · manual add",
      "compat.c1.note": "Native per-item hiding",
      "compat.c2.flow": "Device Control and Data Access · prompt + toggle",
      "compat.c2.note": "Native per-item hiding",
      "compat.c3.flow": "Accessibility · prompt + toggle",
      "compat.c3.note": "Experimental separator hide (section)",
      "compat.foot": "Re-checked at every launch; no reinstall needed after macOS updates.",
      "v141.desc": "Single-page dashboard · Selection Padding and live preview removed · compact permission/about cards",
      "v140.desc": "Multi-page UI (ineffective Selection Padding + mock preview) · macOS 14+ · three permission routes · legacy hide"
    }
  };

  const buttons = Array.from(document.querySelectorAll(".lang-btn"));
  const metaDesc = document.getElementById("meta-desc");
  const onEnPath = /\/en\/?$/.test(location.pathname);
  let saved = null;
  try { saved = localStorage.getItem("mb-lang"); } catch (e) { /* private mode */ }

  function applyLang(lang) {
    if (!dict[lang]) lang = "zh";
    const t = dict[lang];
    document.documentElement.lang = lang === "zh" ? "zh-CN" : "en";
    document.documentElement.dataset.lang = lang;
    document.title = lang === "zh"
      ? "MenuBar Studio · 菜单栏工坊 — 轻量的 macOS 14+ 菜单栏工具"
      : "MenuBar Studio — a one-page macOS menu bar manager for macOS 14+";

    document.querySelectorAll("[data-i18n]").forEach((el) => {
      const key = el.getAttribute("data-i18n");
      if (key in t) el.textContent = t[key];
    });
    document.querySelectorAll("[data-i18n-html]").forEach((el) => {
      const key = el.getAttribute("data-i18n-html");
      if (key in t) el.innerHTML = t[key];
    });
    document.querySelectorAll("[data-i18n-alt]").forEach((el) => {
      const key = el.getAttribute("data-i18n-alt");
      if (key in t) el.setAttribute("alt", t[key]);
    });
    document.querySelectorAll("[data-i18n-aria]").forEach((el) => {
      const key = el.getAttribute("data-i18n-aria");
      if (key in t) el.setAttribute("aria-label", t[key]);
    });
    if (metaDesc) metaDesc.setAttribute("content", t["meta.desc"]);

    buttons.forEach((b) => {
      const on = b.dataset.lang === lang;
      b.classList.toggle("active", on);
      b.setAttribute("aria-pressed", on ? "true" : "false");
    });
    try { localStorage.setItem("mb-lang", lang); } catch (e) { /* ignore */ }
  }

  buttons.forEach((b) => b.addEventListener("click", () => {
    const lang = b.dataset.lang;
    const wantEnPath = lang === "en";
    const isFile = location.protocol === "file:";
    if (!isFile && wantEnPath !== onEnPath) {
      try { localStorage.setItem("mb-lang", lang); } catch (e) { /* ignore */ }
      location.href = onEnPath ? "../" : "en/";
      return;
    }
    applyLang(lang);
  }));

  const browserLang = (navigator.language || "zh").toLowerCase();
  const initial = onEnPath ? "en" : (saved && dict[saved] ? saved : (browserLang.startsWith("zh") ? "zh" : "en"));
  applyLang(initial);
})();
