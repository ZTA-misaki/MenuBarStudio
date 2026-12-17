/* MenuBar Studio landing page — tiny bilingual switch (no dependencies). */
(() => {
  const dict = {
    zh: {
      "meta.desc": "MenuBar Studio 是一款轻量、纯本地的 macOS 27 菜单栏工具：实时预览调节图标间距，隐藏不需要的图标，支持五种语言。免费开源（MIT）。",
      "skip": "跳到主内容",
      "nav.features": "功能",
      "nav.preview": "界面",
      "nav.install": "安装",
      "nav.versions": "版本",
      "nav.github": "GitHub 项目",
      "nav.download": "下载 DMG",
      "hero.badge": "v1.3.1 · macOS 27 · Apple Silicon · 开源 MIT",
      "hero.title": "让菜单栏，<br><span class=\"grad\">井然有序。</span>",
      "hero.lead": "MenuBar Studio 是一款轻量、纯本地的 macOS 27 菜单栏工具。拖动滑块实时预览图标间距，一键隐藏不需要的图标——五种语言，无网络、无遥测。",
      "hero.download": "下载 DMG",
      "hero.github": "GitHub 项目",
      "hero.release": "v1.3.1 更新说明",
      "hero.docs": "安装与授权指引",
      "hero.stat1": "间距可调",
      "hero.stat2": "界面语言",
      "hero.stat3": "网络请求",
      "hero.shotAlt": "MenuBar Studio 图标间距页：拖动滑块实时预览图标间距",
      "hero.tag1": "实时预览",
      "hero.tag2": "5 种语言 · 纯本地",
      "features.title": "小而顺滑，只做该做的事。",
      "features.lead": "一个原生小工具，把菜单栏整理得恰到好处。没有账号、没有订阅、没有后台守护进程。",
      "f1.t": "实时预览",
      "f1.d": "拖动滑块，间距即时变化；松手自动应用，只重启真正拥有图标的第三方应用。",
      "f2.t": "隐藏图标",
      "f2.d": "隐藏 9 个系统项目、4 组扩展，或整个应用的图标；「全部显示」或退出即恢复。",
      "f3.t": "五种语言",
      "f3.d": "简体中文、English、日本語、한국어、Русский；右上角一点即切，自动记住。",
      "f4.t": "纯本地，只读",
      "f4.d": "不联网、无遥测；辅助功能仅用于只读识别菜单栏项目，不读取窗口内容与按键。",
      "f5.t": "小而顺滑",
      "f5.d": "原生 SwiftUI + AppKit，无第三方依赖；图标间距与隐藏图标页同样流畅。",
      "f6.t": "开源 MIT",
      "f6.d": "源码、构建与 DMG 打包脚本都在 GitHub，可自行审计、修改和构建。",
      "gallery.title": "每个细节，都看得见。",
      "gallery.lead": "同一套安静的设计，贯穿隐藏图标、权限引导和五种语言。",
      "g1.cap": "隐藏图标 · 紧凑权限卡",
      "g1.alt": "隐藏图标页与紧凑权限卡",
      "g2.cap": "关于 · 工作原理",
      "g2.alt": "关于页 · 工作原理与隐私说明",
      "g3.cap": "四种语言的权限引导 · English / 日本語 / 한국어 / Русский（中文同样完整）",
      "g3.alt": "English、日本語、한국어、Русский 四种语言的权限引导卡片",
      "install.title": "三步，和凌乱的菜单栏说再见。",
      "install.lead": "需要 macOS 27（Apple Silicon）。下载、拖入、按提示授权即可，无需安装其他组件。",
      "s1.t": "下载并打开 DMG",
      "s1.d": "下载 2.8 MB 的 DMG 安装包，双击打开。",
      "s2.t": "拖进「应用程序」",
      "s2.d": "把 MenuBar Studio.app 拖入 Applications。首次启动若提示无法验证，请右键 App →「打开」（ad-hoc 签名，未公证）。",
      "s3.t": "授权辅助功能（可选）",
      "s3.d": "点卡片上的「打开授权设置…」，按 3 步在「系统与App保护覆盖」添加应用；未授权也能在受限后备模式下使用。",
      "install.download": "下载 DMG",
      "install.github": "GitHub 项目",
      "install.release": "Release 说明与全部附件 ↗",
      "install.meta": "macOS 27 · Apple Silicon · MIT License · 2.8 MB",
      "cta.title": "喜欢这个小工具？",
      "cta.desc": "在 GitHub 上查看源码、提交反馈，或把它推荐给朋友。",
      "cta.button": "在 GitHub 查看项目",
      "versions.title": "从 1.1.0 到 1.3.1。",
      "versions.lead": "每个历史版本都已归档到 GitHub Releases，可下载 DMG、zip 与校验值。旧版本仅作对比与回退，建议使用最新的 1.3.1。",
      "versions.col2": "内容",
      "versions.col3": "下载",
      "versions.latest": "最新",
      "v131.desc": "精简权限卡、顺滑滚动、DMG 安装包",
      "v130.desc": "权限卡精简、滚动修复、文档精简",
      "v122.desc": "非中文权限卡完全本地化，真实系统名称",
      "v121.desc": "修复权限卡真实鼠标点击被拦截",
      "v120.desc": "五种语言、右上角常驻语言切换器",
      "v111.desc": "macOS 27.3 手动授权流程与带时间反馈",
      "v110.desc": "首个版本：菜单栏清单、间距与隐藏",
      "versions.note": "更早的 1.0.0 / 1.0.1 是尚未入库的本地原型，没有保留构建；Git 历史自 1.1.0 开始。1.3.1 为当前推荐版本（Latest）。",
      "footer.tagline": "让菜单栏，井然有序。",
      "footer.note": "纯本地运行 · 无网络 · 无遥测 · 开源 MIT",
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
      "footer.top": "回到顶部 ↑"
    },
    en: {
      "meta.desc": "MenuBar Studio is a lightweight, fully local menu bar utility for macOS 27: adjust icon spacing with live preview, hide icons you don't need, in five languages. Free and open source (MIT).",
      "skip": "Skip to content",
      "nav.features": "Features",
      "nav.preview": "Preview",
      "nav.install": "Install",
      "nav.versions": "Versions",
      "nav.github": "GitHub",
      "nav.download": "Download DMG",
      "hero.badge": "v1.3.1 · macOS 27 · Apple Silicon · Open-source MIT",
      "hero.title": "Your menu bar,<br><span class=\"grad\">in perfect order.</span>",
      "hero.lead": "MenuBar Studio is a lightweight, fully local menu bar utility for macOS 27. Preview icon spacing as you drag, hide the icons you don't need — five languages, no network, no telemetry.",
      "hero.download": "Download DMG",
      "hero.github": "GitHub project",
      "hero.release": "v1.3.1 release notes",
      "hero.docs": "Setup & permission guide",
      "hero.stat1": "spacing range",
      "hero.stat2": "interface languages",
      "hero.stat3": "network requests",
      "hero.shotAlt": "MenuBar Studio Icon Spacing page: drag sliders to preview menu bar spacing in real time",
      "hero.tag1": "Live preview",
      "hero.tag2": "5 languages · 100% local",
      "features.title": "Small, smooth, and focused.",
      "features.lead": "A native little utility that puts your menu bar in order. No account, no subscription, no background daemon.",
      "f1.t": "Live preview",
      "f1.d": "Drag a slider and see spacing change instantly. Release to apply — only third-party apps that actually own icons are relaunched.",
      "f2.t": "Hide icons",
      "f2.d": "Hide 9 built-in items, 4 extension groups, or every icon from an app. “Show All” or quitting restores everything.",
      "f3.t": "Five languages",
      "f3.d": "简体中文, English, 日本語, 한국어, Русский — switch from the top-right corner anytime; your choice is remembered.",
      "f4.t": "Local & read-only",
      "f4.d": "No network, no telemetry. Accessibility is used only for read-only menu bar discovery — never window contents or keystrokes.",
      "f5.t": "Tiny & fast",
      "f5.d": "Native SwiftUI + AppKit with zero third-party dependencies; Icon Spacing and Hide Icons scroll equally smoothly.",
      "f6.t": "Open source, MIT",
      "f6.d": "Source, build scripts and the DMG packager live on GitHub — audit, tweak, and build it yourself.",
      "gallery.title": "Every detail, considered.",
      "gallery.lead": "One calm design across icon hiding, the permission guide, and all five languages.",
      "g1.cap": "Hide Icons · compact permission card",
      "g1.alt": "Hide Icons page with the compact permission card",
      "g2.cap": "About · how it works",
      "g2.alt": "About page · how it works and privacy notes",
      "g3.cap": "The permission guide in English / 日本語 / 한국어 / Русский (Chinese is just as complete)",
      "g3.alt": "Permission guide cards in English, Japanese, Korean and Russian",
      "install.title": "Three steps to a calmer menu bar.",
      "install.lead": "Requires macOS 27 (Apple Silicon). Download, drag, and follow the permission prompt — nothing else to install.",
      "s1.t": "Download & open the DMG",
      "s1.d": "Get the 2.8 MB DMG installer and open it.",
      "s2.t": "Drag to Applications",
      "s2.d": "Drag MenuBar Studio.app into Applications. If macOS warns it can’t be verified on first launch, right-click the app → Open (ad-hoc signed, not notarized).",
      "s3.t": "Grant Accessibility (optional)",
      "s3.d": "Click “Open Permission Settings…” and follow the three steps in “System & App Protection Override”; without it, the app still works in a limited fallback mode.",
      "install.download": "Download DMG",
      "install.github": "GitHub project",
      "install.release": "Release notes & all assets ↗",
      "install.meta": "macOS 27 · Apple Silicon · MIT License · 2.8 MB",
      "cta.title": "Like this little tool?",
      "cta.desc": "Browse the source on GitHub, open an issue, or share it with a friend.",
      "cta.button": "View on GitHub",
      "versions.title": "From 1.1.0 to 1.3.1.",
      "versions.lead": "Every past build is archived on GitHub Releases with a DMG, zip and checksums. Older versions are for reference or rollback — 1.3.1 is recommended.",
      "versions.col2": "Highlights",
      "versions.col3": "Download",
      "versions.latest": "Latest",
      "v131.desc": "Compact permission card, smooth scrolling, DMG installer",
      "v130.desc": "Compact card, scroll fix, slimmer docs",
      "v122.desc": "Fully localised permission guide with real system labels",
      "v121.desc": "Fixed real mouse clicks on the permission card",
      "v120.desc": "Five languages, persistent top-right switcher",
      "v111.desc": "Manual macOS 27.3 permission flow & timestamped feedback",
      "v110.desc": "First release: menu bar inventory, spacing & hiding",
      "versions.note": "The earlier 1.0.0 / 1.0.1 were local prototypes never committed, and no builds were kept; git history starts at 1.1.0. 1.3.1 is the current recommended (Latest) version.",
      "footer.tagline": "Your menu bar, in perfect order.",
      "footer.note": "Fully local · no network · no telemetry · open source (MIT)",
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
      "footer.top": "Back to top ↑"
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
