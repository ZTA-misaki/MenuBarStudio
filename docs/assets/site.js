/* MenuBar Studio landing page — tiny bilingual switch (no dependencies). */
(() => {
  const dict = {
    zh: {
      "meta.desc": "MenuBar Studio 是一款轻量、纯本地的 macOS 14+ 菜单栏工具：自动识别系统版本并匹配授权指引，实时调节图标间距；macOS 27 逐项隐藏图标，旧系统提供实验性分隔条隐藏。所有功能集中在一页仪表盘，五种语言，免费开源（MIT）。",
      "skip": "跳到主内容",
      "nav.features": "功能",
      "nav.preview": "界面",
      "nav.install": "安装",
      "nav.versions": "版本",
      "nav.github": "GitHub 项目",
      "nav.download": "下载 DMG",
      "hero.badge": "v1.4.1 · macOS 14+ · Apple Silicon · 开源 MIT",
      "hero.title": "让菜单栏，<br><span class=\"grad\">井然有序。</span>",
      "hero.lead": "MenuBar Studio 是一款轻量、纯本地的 macOS 14+ 菜单栏工具，所有功能集中在一页仪表盘。启动时自动识别系统版本并匹配授权指引：拖动滑块，真实菜单栏立即采用新间距（无需模拟预览）；macOS 27 逐项隐藏图标，旧系统提供实验性的分隔条隐藏。五种语言，无网络、无遥测。",
      "hero.download": "下载 DMG",
      "hero.github": "GitHub 项目",
      "hero.release": "v1.4.1 更新说明",
      "hero.docs": "安装与授权指引",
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
      "s1.t": "下载并打开 DMG",
      "s1.d": "下载 2.9 MB 的 DMG 安装包，双击打开。",
      "s2.t": "拖进「应用程序」",
      "s2.d": "把 MenuBar Studio.app 拖入 Applications。首次启动若提示无法验证，请右键 App →「打开」（ad-hoc 签名，未公证）。",
      "s3.t": "授权辅助功能（自动匹配系统）",
      "s3.d": "点「查看授权步骤」展开按系统匹配的 3 步：27.3+ 在「系统与 App 保护覆盖」手动添加；27.0–27.2 在「设备控制与数据访问」允许；macOS 14–26 在「辅助功能」中开启。返回后约 1–2 秒自动识别。",
      "install.download": "下载 DMG",
      "install.github": "GitHub 项目",
      "install.release": "Release 说明与全部附件 ↗",
      "install.meta": "macOS 14+ · Apple Silicon · MIT License · 2.9 MB",
      "cta.title": "喜欢这个小工具？",
      "cta.desc": "在 GitHub 上查看源码、提交反馈，或把它推荐给朋友。",
      "cta.button": "在 GitHub 查看项目",
      "versions.title": "从 1.1.0 到 1.4.1。",
      "versions.lead": "每个历史版本都已归档到 GitHub Releases，可下载 DMG、zip 与校验值。v1.4.1 是单页仪表盘新版，删除了无效的「选中边距」与实时预览；旧版本仅作对比与回退，建议使用最新版。",
      "versions.col2": "内容",
      "versions.col3": "下载",
      "versions.latest": "最新",
      "v131.desc": "首个公开版：DMG、精简权限卡与五语（仅 macOS 27）",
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
      "nav.install": "Install",
      "nav.versions": "Versions",
      "nav.github": "GitHub",
      "nav.download": "Download DMG",
      "hero.badge": "v1.4.1 · macOS 14+ · Apple Silicon · Open-source MIT",
      "hero.title": "Your menu bar,<br><span class=\"grad\">in perfect order.</span>",
      "hero.lead": "MenuBar Studio is a lightweight, fully local menu bar utility for macOS 14 and later, with every control on one dashboard. At launch it detects your macOS version and matches the permission guide: drag the slider and the real menu bar adopts the spacing right away (no mock preview); per-item hiding on macOS 27, and an experimental separator hide on older systems. Five languages, no network, no telemetry.",
      "hero.download": "Download DMG",
      "hero.github": "GitHub project",
      "hero.release": "v1.4.1 release notes",
      "hero.docs": "Setup & permission guide",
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
      "s1.t": "Download & open the DMG",
      "s1.d": "Get the 2.9 MB DMG installer and open it.",
      "s2.t": "Drag to Applications",
      "s2.d": "Drag MenuBar Studio.app into Applications. If macOS warns it can’t be verified on first launch, right-click the app → Open (ad-hoc signed, not notarized).",
      "s3.t": "Grant Accessibility (version-aware)",
      "s3.d": "Click “Show permission steps” to expand the 3 steps matched to your macOS: 27.3+ adds the app under “System & App Protection Override”; 27.0–27.2 allows it in “Device Control and Data Access”; macOS 14–26 uses “Accessibility”. It’s detected in ~1–2 seconds after you return.",
      "install.download": "Download DMG",
      "install.github": "GitHub project",
      "install.release": "Release notes & all assets ↗",
      "install.meta": "macOS 14+ · Apple Silicon · MIT License · 2.9 MB",
      "cta.title": "Like this little tool?",
      "cta.desc": "Browse the source on GitHub, open an issue, or share it with a friend.",
      "cta.button": "View on GitHub",
      "versions.title": "From 1.1.0 to 1.4.0.",
      "versions.lead": "Every past build is archived on GitHub Releases with a DMG, zip and checksums. v1.4.1 is the single-page dashboard refresh, removing the ineffective Selection Padding slider and the mock preview; older versions are for reference or rollback — use the latest.",
      "versions.col2": "Highlights",
      "versions.col3": "Download",
      "versions.latest": "Latest",
      "v131.desc": "First public release: DMG, compact permission card, five languages (macOS 27 only)",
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
  let saved = null;
  try { saved = localStorage.getItem("mb-lang"); } catch (e) { /* private mode */ }

  function applyLang(lang) {
    if (!dict[lang]) lang = "zh";
    const t = dict[lang];
    document.documentElement.lang = lang === "zh" ? "zh-CN" : "en";
    document.documentElement.dataset.lang = lang;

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
    if (metaDesc) metaDesc.setAttribute("content", t["meta.desc"]);

    buttons.forEach((b) => {
      const on = b.dataset.lang === lang;
      b.classList.toggle("active", on);
      b.setAttribute("aria-pressed", on ? "true" : "false");
    });
    try { localStorage.setItem("mb-lang", lang); } catch (e) { /* ignore */ }
  }

  buttons.forEach((b) => b.addEventListener("click", () => applyLang(b.dataset.lang)));

  const browserLang = (navigator.language || "zh").toLowerCase();
  const initial = saved && dict[saved] ? saved : (browserLang.startsWith("zh") ? "zh" : "en");
  applyLang(initial);
})();
