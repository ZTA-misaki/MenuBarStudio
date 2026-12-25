# Changelog

All notable changes to MenuBar Studio are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html). Versions are the app's `CFBundleShortVersionString`; `CFBundleVersion` is the build number.

## [Unreleased]

_No unreleased changes._

## [1.4.2] - 2026-12-25

Safer app restart, bounded menu-bar scanning, and CI. Released as **1.4.2 / build 12**.

### Fixed
- Spacing changes restart apps gracefully (terminate, force-terminate only on timeout) with PID ownership checks instead of force-killing.
- Menu-bar inventory AX scanning concurrency capped to avoid stalls; visibility callbacks delivered on the main thread.
- Private view state storage made internal so memberwise initializers are accessible across files.

### Changed
- AppModel split into spacing/visibility extensions; unused Shell helper removed.
- README first screens results-oriented with a compatibility summary.

### Added
- GitHub Actions CI: localization check, compatibility checks, app-bundle build on every push.

## [1.4.1] - 2026-12-17

Single-page UI refresh plus the Selection Padding removal. Released as **1.4.1 / build 11**; package links are in the GitHub Release and in [docs/VERSIONS.md](docs/VERSIONS.md).

### Removed

- **Live-preview widget.** `MenuBarPreview` (the mock menu-bar strip with sample icons and its `6 + spacing * 0.95` gap approximation) and `PreviewSample` are gone — the real menu bar already updates live, so the preview was redundant. The “拖动即预览” header badge, preview labels, the separate Preview gap, and preview-only strings (`实时预览`, `拖动即预览`, `实时间距预览`, `第三方图标随滑块变化`, `菜单栏实时预览，当前间距 %1$d 点`, the old spacing footnotes) were removed. The slider's VoiceOver label is now `图标间距滑块，当前 %1$d 点`.
- **Selection Padding control.** The ineffective 0–16 pt `选中边距` / “Selection Padding” slider was removed. Supporting state (`padding`, `initialPadding`, `appliedPadding`, `setPadding`, `paddingRow`) and all related strings are gone; icon spacing is one 0–16 pt slider. The app no longer writes `NSStatusItemSelectionPadding`.
- **Legacy preference cleanup.** On launch the app deletes a leftover host-level `NSStatusItemSelectionPadding` value and `UserDefaults.initialPadding` written by 1.4.0/earlier, keeping `NSStatusItemSpacing` untouched.

### Changed

- **Single-page dashboard redesign.** Sidebar navigation and `AppTab` / `currentTab` are gone. `RootView` now has a pinned header (brand, live hidden-state pill, language switcher, quit) and one scrolling page: permission banner, then a two-column dashboard with **Icon Spacing + About/status** on the left and **Hide Icons** on the right. All features — spacing slider/auto-apply/reset/apply/participant chips, system/extras/app hiding, add-app picker, permissions, five languages, about/status and quit — are on that page.
- **Compact permission card.** The card's header row now carries the purpose, flow hint, **Open Permission Settings…**, **Re-check** and a **Show/Hide permission steps** toggle; the three steps and `为什么需要辅助功能？` disclosure expand in place. **Re-check** auto-expands the steps so the feedback (“请按上方步骤操作”) always has visible steps above it. The long explanation remains behind the disclosure.
- **Compact About/status card.** The separate About page is replaced by a small card in the left column: app/version/GitHub row, privacy/MIT line, and a 2×2 status grid (macOS version, Accessibility, current spacing, hiding state); the old feature grid and long “how it works” copy were retired.
- **Hide tiles tightened.** Icon/spacing/padding/toggle sizes and type sizes were reduced so Chinese titles and details stay untruncated at the 960 pt minimum window width; English was checked at a 1165 pt window. The hide section header carries the “全部可见 / 已隐藏 N 项” pill and **全部显示**; the old full-width status banner was removed.
- **Localisation: 256 keys × 5 tables** (down from 259 in 1.4.0); 7 new keys added for the dashboard (查看/收起授权步骤, slider label, short spacing footnote, compact About summary/footer note, GitHub help) and 8 preview/legacy keys removed. `Scripts/check_localization.py` passes (en/ko/ru contain no Han/CJK punctuation).
- **Docs & screenshots.** `README.md`, `README.zh-CN.md`, `docs/ARCHITECTURE.md`, `docs/TESTING.md`, `docs/VERSIONS.md`, `docs/index.html` / `assets/site.js` and the screenshot set were updated. New captures: `dashboard.jpg`, `dashboard-hidden.jpg`, `dashboard-lower.jpg`, `permission-steps.jpg`. Old separate-page captures and `languages.png` / `permission-card-languages.png` predate this refresh and are marked historical.
- `docs/TESTING.md` records the live pass on macOS 27.3: 0→12→0 pt spacing applied to 5 apps, battery hide → header/hide/About all show `已隐藏 1 项`, reveal-all restores, English switch, permission steps expand/collapse + re-check feedback, add-app picker overlay open/close, and compact About values.
- **Packaging & release.** `MenuBar-Studio-1.4.1.dmg` (UDZO, HFS+, drag-install with Applications symlink and updated install notes), `MenuBar-Studio-1.4.1.zip`, and `SHA256SUMS.txt`; ad-hoc signed; tested/verified on macOS 27.3. GitHub Release tag `v1.4.1`; Pages/README/version archive updated. `Info.plist` bumped to `1.4.1` / build `11`.


## [1.4.0] - 2026-12-17

Compatibility release: runs on macOS 14 and later (Apple Silicon), detects the running macOS at every launch, and selects the matching permission guide and hiding implementation. Native per-item hiding remains macOS 27-only; macOS 14–26 get an experimental separator hide.

### Added

- **macOS 14+ compatibility.** Deployment target lowered from macOS 27.0 to **macOS 14.0** (`Info.plist` `LSMinimumSystemVersion 14.0`; `-target arm64-apple-macos14.0`; Objective-C shim built with `-mmacosx-version-min=14.0`). App code compiles with zero availability errors for 14.0; the bundle reports `minos 14.0`.
- **Version-aware permission routing.** New `SystemCompatibility` / `PermissionFlow` selects three guides from the real OS version: macOS 14–26 → Accessibility (+ system prompt); macOS 27.0–27.2 → Device Control and Data Access (+ system prompt); macOS 27.3+ → System & App Protection Override (manual add, no prompt). The card states `已按 macOS <version> 自动匹配授权指引。`, shows the matching header and 3 steps, and includes a fallback hint for renamed panes after future updates. `AXIsProcessTrustedWithOptions(prompt: true)` is called only on macOS 14–27.2, preserving the 27.3 no-prompt/no-block behaviour.
- **Best-available hiding backend, re-probed every launch.** `HidingBackend` selects native `MenuBarClientCore` visibility (macOS 27+, framework probed at runtime), experimental separator fallback (macOS 14–26, or a future system whose native framework is missing), or an unavailable explanation (macOS 27.x without the framework). No assumptions about future OS versions; no reinstall required for an OS update.
- **Separator hiding (experimental, macOS 14–26).** New `LegacyDividerHider` creates an `arrow.left.and.right` `NSStatusItem` (`autosaveName` remembers the position), expands it to a bounded width (`max(500, min(screenWidth + 200, 4000))` pt) to push every icon to its left off-screen, collapses it for Command-drag repositioning, and removes it on quit. Section-based, not per-item; no private APIs; no Accessibility grant. State is persisted; **Restore All Icons**, turning the switch off, or quitting restores everything.
- **Compatibility UI.** About page adds a compatibility banner (`兼容模式 · macOS x.y`), a dynamic hiding-backend status (`可用` / `分隔条（实验性）` / `不可用（需 macOS 27）`), a `分隔条隐藏中` state, dynamic feature cards, version-aware spacing/hiding/permission explanations, and a compatibility-mode pill. The sidebar shows `兼容模式` / the experimental fallback hint when native hiding is unavailable; Hide Icons replaces per-item toggles with the unavailable + experimental separator cards. The permission card shows the matched guide plus a fallback hint; the Spacing footnote explains macOS 14–26 behaviour.
- **QA version override.** `--os-override 26.6` / `--os-override=27.2`, `MENUBAR_STUDIO_OS_OVERRIDE=26.6`, or the temporary default `qaOSOverride` selects the guide/backend for compatibility testing; cleared before release and never persisted by the app.
- **Routing self-test.** `Scripts/check_compatibility.swift` — 59 checks covering 14–28 flows, prompt safety, hiding support, fallback eligibility, version strings, parsing and override precedence. All pass.
- **Pages & version archive (from this cycle).** Bilingual landing page at <https://zta-misaki.github.io/MenuBarStudio/>; archived Releases for v1.1.0–v1.3.0; [docs/VERSIONS.md](docs/VERSIONS.md); "Version history" section now tops out at v1.4.0 with v1.3.1 archived.
- **Localisation: 259 keys.** 40 new keys for compatibility/legacy copy in all five tables (en/ko/ru zero Han/CJK punctuation; ja free of Chinese labels); `Scripts/check_localization.py` passes.

### Changed

- Version **1.4.0 (build 10)**; app icon/shell unchanged. `README.md`, `README.zh-CN.md`, `docs/TROUBLESHOOTING.md`, `docs/TESTING.md`, `docs/ARCHITECTURE.md` and `docs/VERSIONS.md` updated for macOS 14+, the three permission routes and the legacy separator hide.
- `isHidingActive` now requires the native visibility backend; persisted per-item selections on macOS 14–26 are kept but never applied. The primary permission button keeps the label `打开授权设置…` on every system and performs the appropriate prompt + pane open.
- About footer: `为 macOS 27 打造 · 兼容 macOS 14 及以上 · 所有数据仅保存在本机`; permission details no longer claim the 27.3-only flow on older systems.

### Known limitations

- macOS 14–26 runtime was verified on macOS 27.3 with version overrides (routing, UI, divider status item creation/expansion); it has **not** been tested on real macOS 14–26 hardware or VMs yet. The real legacy permission prompt, spacing effect and divider hide need a device pass (see [docs/TESTING.md](docs/TESTING.md)).
- Separator hiding is section-based, not per-item, is experimental, and may vary across macOS versions; on macOS 27 it is not offered (native per-item hiding is used instead).
- A future macOS that changes its private visibility framework, `AXExtrasMenuBar`, or system-preference spacing may still need an app update; the app degrades without crashing and the permission card includes a renamed-pane fallback hint.

## [1.3.1] - 2026-12-17

Packaging-only release: no app behaviour changes; app code is identical to 1.3.0.

### Changed

- **DMG installer as the primary download.** `MenuBar-Studio-1.3.1.dmg` (UDZO, HFS+; the volume contains `MenuBar Studio.app`, an `Applications` symlink for drag-install and `安装说明.txt`) — open it and drag the app into Applications. `MenuBar-Studio-1.3.1.zip` remains available as an alternative, and `SHA256SUMS.txt` lists checksums.
- New reproducible `Scripts/package_dmg.sh` builds the DMG from `dist/MenuBar Studio.app` with `hdiutil` (stages the app, an Applications symlink and the install notes; verifies the image). Release assets are hyphenated with no spaces so `SHA256SUMS.txt` matches the files exactly as downloaded from GitHub.
- Version bumped to 1.3.1 (build 9); screenshots, translations and app behaviour are unchanged from 1.3.0.

## [1.3.0] - 2026-12-17

Makes the permission card concise, fixes janky scrolling on Icon Spacing, and slims the documentation.

### Changed

- **Compact permission card, all five languages.** The card is now a short title + 推荐 badge, one-line subtitle, short note, **3 short steps**, the two buttons, short feedback, and a collapsed **为什么需要辅助功能？** disclosure that holds the full explanation. The old long intro, 4-step copy and long feedback are no longer shown (their keys remain in the tables). Chinese card height dropped from ~516 px to ~311 px (~40% shorter). Feedback is now `已打开设置页，请按上方步骤操作。` and `尚未检测到授权（%1$@ 检查）· 请按上方步骤操作。`. The real macOS 27.3 labels from 1.2.2 are kept.
- **Translation tables: 219 keys each** (9 new compact-card keys per language; old unused keys remain). `Scripts/check_localization.py` passes all five tables (en/ko/ru zero Han characters and zero CJK punctuation; ja contains no Chinese labels or notes).
- **Documentation slimmed.** The README is now a short landing page; architecture, testing, troubleshooting, contributing and security docs were cut down; release history lives here. Screenshots refreshed for the compact card (`spacing.jpg`, `about.jpg`, `hide-permission.jpg`, `languages.png`, `permission-card-languages.png`).

### Fixed

- **Icon Spacing scrolled at ~39 fps while Hide Icons ran at ~120 fps.** The pulsing `StatusDot` in the preview footer ran `withAnimation(.easeOut(duration: 1.9).repeatForever(autoreverses: false))` inside the ScrollView content, invalidating the preview layers every frame; `sample` showed heavy main-thread software rasterisation (`CABackingStoreUpdate_` → `ripc_DrawShading` → `rgba64_image_mark`) through the preview's blurred glows and shadows. The preview footer now uses a static green dot; the sidebar pulse outside the scroll content and the original glow look are unchanged. Measured before: 393 frames / 10 s, mean 25.47 ms, p95 48.22 ms, max 61.78 ms, 255 frames >20 ms, 132 >33 ms. After: 1199 frames, mean 8.34 ms, p95 8.83 ms, max 16.65 ms, 0 frames >20/33 ms — matching Hide Icons (1200 frames, mean 8.33 ms, p95 9.11 ms, max 11.87 ms, 0 drops). The temporary `ScrollProbe` was removed before release.

## [1.2.2] - 2026-12-17

Completes the localisation of the permission flow: the English, Japanese, Korean and Russian permission cards no longer show any Chinese system labels, and use the real macOS 27.3 UI names for each language.

### Changed

- **Permission guide fully localised.** All six permission-flow strings in `en`, `ja`, `ko` and `ru` were rewritten with the actual macOS 27.3 System Settings names for that language — no Chinese labels, no “Chinese UI: …” notes, no Chinese parentheses. Labels were taken from the installed macOS 27.3 `SecurityPrivacyExtension.appex` `Localizable.loctable` and cross-checked against Apple's localized support article for each language ([en-us](https://support.apple.com/en-us/149699), [ja-jp](https://support.apple.com/ja-jp/149699), [ko-kr](https://support.apple.com/ko-kr/149699), [ru-ru](https://support.apple.com/ru-ru/149699)), plus an English MacWhisper walkthrough.
- **About → 权限与隐私** now uses the same official names in all four non-Chinese languages (e.g. ja 「システムとアプリの保護の上書き」, ko “시스템 및 앱 보호 기능 오버라이드”, ru «Обход защиты системы и приложений»).
- **Stricter validation.** `Scripts/check_localization.py` now requires en/ko/ru to contain **zero** Han characters and **zero** CJK punctuation (U+3000–U+303F, U+FF00–U+FFEF) anywhere; Japanese may use kanji, kana and Japanese punctuation but is rejected if a listed Chinese system label or note remains. All five 210-key tables pass.
- **Punctuation cleanup.** Korean quotation marks were normalised to Korean quotes (no `「…」`); English's remaining `「≪」` became `“≪”`; all remaining CJK punctuation was removed from en/ko/ru.
- New screenshot `docs/screenshots/permission-card-languages.png` — the permission card in English, 日本語, 한국어 and Русский. Layout and other screenshots are unchanged.

### Fixed

- Chinese System Settings labels and “Chinese UI” notes no longer appear in non-Chinese permission cards. Wrong or literal translations were replaced with the real macOS UI names — for example ja 「最近の要求」 (not 「最近のリクエスト」), 「アプリを選択…」 (not 「Appを選択…」), 「システムとアプリの保護の上書き」 (not 「システムとAppの保護の上書き」); ko “시스템 및 앱 보호 기능 오버라이드” (not “덮어쓰기”); ru «Обход защиты системы и приложений» (not «Переопределение…»), «Недавно запрошено» (not «Недавние запросы»), «Выбрать приложение…».
- This supersedes the 1.2.0/1.2.1 policy of keeping the Chinese label in parentheses for reference. Those historical entries describe earlier behaviour; the current en/ja/ko/ru tables contain no Chinese labels or notes (en/ko/ru: no Han characters or CJK punctuation at all; ja: official Japanese labels only).

## [1.2.1] - 2026-12-17

Fixes a hit-testing bug that swallowed real mouse clicks on the Icon Spacing page's permission card.

### Fixed

- **Real mouse clicks on the Icon Spacing page's permission buttons were intercepted by the decorative preview.** The `MenuBarPreview` strip below the card draws oversized blurred glow circles (320 / 280 / 220 px, blur 85–95) and a shadow. They were visually clipped by `.clipShape`, but the hit-test area still extended upward over the permission card and swallowed real mouse clicks on both `重新检查` and `打开授权设置…`. Verified with real system input: mouse-down/up reached the window with the app active and the window key, but no action ran; `AXPress` on the same buttons did run the action, and the Hide page (no preview) worked. `MenuBarPreview` is now marked `.allowsHitTesting(false)`; a real click on `重新检查` runs the action and shows the timestamped `尚未检测到授权…` feedback, and a real click on `打开授权设置…` opens System Settings on the `系统与 App 保护覆盖` pane (~0.2 s to the settings process; pane title confirmed once loaded, ~1.5–2.6 s) with the `已打开「系统与 App 保护覆盖」页面…` note visible.
- **The "page opened" confirmation was overwritten by the activation notification from the same click.** `handleAppBecameActive` now ignores the `didBecomeActive` that follows a `.settingsOpened` state within ~1.2 s; the note stays on screen, and a later return from System Settings still produces a fresh `notTrusted` result.
- **The first click on an inactive window could be consumed by activation.** The main window is now a `FirstClickWindow` (`NSWindow` subclass), which activates the app and makes the window key before dispatching an inactive `leftMouseDown`, so the same click can reach the button.

### Changed

- The Spacing page preview is explicitly non-hit-testing; the layout and appearance are unchanged (the 1.2.0 screenshots remain visually accurate).
- The 1.2.0 prompt-API removal and all 1.2.0 localisation changes are kept.

## [1.2.0] - 2026-12-17

Adds a five-language interface and removes the blocking prompt-API delay from the Accessibility permission button. (Real mouse clicks on the Spacing page's permission card were still intercepted by a decorative preview and were fixed in 1.2.1.)

### Added

- **Five interface languages:** Simplified Chinese (`zh-Hans`), English (`en`), Japanese (`ja`), Korean (`ko`) and Russian (`ru`), selectable at any time. App names are localised too (菜单栏工坊 / MenuBar Studio / メニューバー工房 / 메뉴바 스튜디오 / MenuBar Studio).
- **Persistent top-right language switcher.** A segmented control (globe + localised `语言设置 / Language Settings` label + all five native language names, active pill in the accent gradient) is pinned above every page and stays visible on Spacing, Hide and About. One click applies immediately without a restart and saves the choice. It is the only language-setting area: there is no language entry in the sidebar, no separate language page, and no language item in the app menu or menu bar menu.
- **Localization infrastructure.** `Sources/Localization/Localization.swift` (`AppLanguage`, `L10n.t/f`, `L10n.current`, `String.localized`) with five JSON tables in `Resources/Localization/` (210 keys each, keyed by the original Simplified Chinese UI string; missing keys fall back to Chinese, then the key). `Scripts/build.sh` copies the tables into `Contents/Resources/Localization`. The default language is the first supported one in macOS preferred languages, else Simplified Chinese; the choice is stored in `appLanguage` and restored on launch.
- **Whole-UI coverage:** window title, sidebar, page text, system-item names and details, preview-strip sample text, permission card and feedback, menus, status-bar menu, tooltips and dynamic notes. In 1.2.0 the non-Chinese permission guide kept the Chinese system labels in parentheses for reference (superseded in 1.2.2, which uses only the real macOS 27.3 names for each language); the About → 权限与隐私 paragraph uses the target-language system names only. App-owned labels remain normally localised.
- **Language-independent dynamic state:** spacing apply notes (`SpacingApplyNote`), `SpacingPhase.failed(Int)`, permission feedback (`AccessibilityFeedback`) and hiding blockers are derived from the current language instead of stored as fixed strings, so state produced before a switch re-renders in the new language. Changing language re-runs the visibility evaluation when hiding is active; AppKit menus, window title and status-item tooltip refresh via the `appLanguageDidChange` notification.
- **`Scripts/check_localization.py`** validates the five tables: key-set parity with `zh-Hans`, printf placeholder parity, no empty values, no stray `%`; in 1.2.0 it allowed Han characters only inside the parenthesised Chinese label references in 「…」 for en/ko/ru (the stricter 1.2.2 rules are described above).

### Changed

- The About page and version display follow the selected language; its 权限与隐私 copy describes the macOS 27.3 flow.
- `打开授权设置…` feedback (`.settingsOpened`) now matches the shortened click path and points to `选择 App…` when the app is not listed under Recently Requested.
- The primary permission button no longer registers an Accessibility request; the app may not appear under Recently Requested on macOS 27.3. Use **+** → **选择 App…** if it is not listed.
- Build output now includes `Contents/Resources/Localization`; `Scripts/check_localization.py` added.

### Fixed

- **Permission primary button could stall for ~8–10 s and open the wrong pane.** 1.1.1 still called `AXIsProcessTrustedWithOptions(prompt: true)` before opening Settings. On macOS 27.3 that call can block for ~8–10 s and open System Settings at the General pane, so the Spacing page's `打开授权设置…` button could appear dead (the Hide page worked once the call was warm). 1.2.0's `beginGrantFlow()` only opens `x-apple.systempreferences:…Privacy_Accessibility`; the prompt API is no longer called, and direct pane opening was verified via the Accessibility action (`AXPress`) at about 1.7 s. **This did not yet make real mouse clicks on the Spacing page effective:** 1.2.0's verification used `AXPress`/window-directed automation, and real clicks were still swallowed by the `MenuBarPreview` hit-test area — a separate follow-up fixed in 1.2.1.
- Localised dynamic feedback: re-check feedback created in one language now re-renders when the language changes, and hiding blockers are produced in the active language.

## [1.1.1] - 2026-12-17

> **Superseded detail:** the 1.1.1 notes below say `打开授权设置…` "registers the request". 1.1.1 still called `AXIsProcessTrustedWithOptions(prompt: true)` before opening the pane; on macOS 27.3 that could block for ~8–10 s and open the wrong pane. 1.2.0 removes the prompt call and only opens the pane directly.

Fixes the Accessibility permission flow on macOS 27.3, where the system no longer shows the old grant alert or adds the app to the permission list automatically.

### Fixed

- **Accessibility card buttons appeared to do nothing on macOS 27.3.** `AXIsProcessTrustedWithOptions(prompt: true)` is suppressed on 27.3 (logs: `display=forceShow` → `phase=notEntitled` → `phase=recentlyDenied via=bundle`), and the app is not added to the permission list by itself. The 1.1.0 `授权辅助功能…` button only called that prompt, and `重新检查` returned without feedback when trust was unchanged. The primary button is now `打开授权设置…`: it registers the request (so the app can appear under Recently Requested) and opens the permission pane directly. `重新检查` always gives visible feedback in the card (timestamped when no grant is seen), and returning to the app refreshes that feedback.
- **Wrong or missing permission instructions on macOS 27.3.** The first-run card now shows the actual flow: in System Settings → Privacy & Security → **系统与 App 保护覆盖** (System & App Protection Override), click **+**, choose 菜单栏工坊 (Recently Requested, or 选择 App… → Applications), then choose **覆盖系统保护 / Override System Protections** — not **选择 Apps / Choose Apps** — confirm the five warnings, allow the override, enter the Mac password and click **修改设置 / Modify Settings**. The card also explains how to recover if 选择 Apps was chosen (remove the entry with **−** and re-add it).
- **Silent re-check.** `重新检查` now always reports a visible result (e.g. `尚未检测到授权（HH:mm:ss 检查）…` or `已授权（HH:mm:ss 检查）。`) instead of returning early without visible feedback.

### Changed

- The About page's 权限与隐私 section now describes the macOS 27.3 manual add + 覆盖系统保护 flow.
- The Accessibility card now has two buttons — `打开授权设置…` and `重新检查` — and the separate `打开系统设置` button was removed. The card shows the numbered four-step guide, a scanning indicator, and a persistent feedback line until a grant is detected.
- Returning to the app (`NSApplication.didBecomeActiveNotification`) re-checks trust and refreshes the permission feedback. The 1.5 s trust poll and automatic inventory load remain.

## [1.1.0] - 2026-12-17

### Added

- **Accessibility-based menu bar inventory.** `MenuBarInventory` scans every running app's `AXExtrasMenuBar` through the public Accessibility API, in parallel on a background queue, with a 0.15 s timeout per app and one 0.5 s retry. It groups owners by bundle ID, counts the items each app publishes, records apps whose menu bar could not be read, and counts menu bar items whose process has no bundle ID.
- **Per-app icon counts.** Spacing chips show a count for multi-icon apps (`×N`); hide tiles show `运行中 · N 个图标`; the Hide page summarises the inventory with `已识别 N 个应用 · M 个菜单栏图标`.
- **First-run Accessibility card** on both the spacing and hide pages, with `授权辅助功能…`, `重新检查` and `打开系统设置` buttons. A 1.5 s timer detects permission changes without restarting the app; revoking permission returns to fallback mode.
- **Safety blockers for hiding.** Hiding is paused (with a reason and an amber `隐藏暂未生效 · N 项待处理` state) when MenuBar Studio itself runs outside `/Applications`, when a visible menu bar app runs outside `/Applications`, when an outside app's menu bar is unreadable, or when an item's process has no bundle ID. A blocker never partially hides icons: the assertion is released and all icons stay visible.
- **Automatic retry** when the blocker state changes after a hide toggle, an app launch/quit, an inventory refresh or a permission change.
- **Known-bundle cache.** Observed menu bar owners (`knownMenuBarBundles`) and their item counts (`knownItemCounts`) are persisted locally so an app that is momentarily missing while relaunching does not drop out of the candidate list. Stale entries for running, readable apps that no longer publish items are pruned after a successful scan.
- **Respawn grace before relaunching.** After `SIGTERM`, MenuBar Studio waits up to 300 ms for an app in `/Applications` and up to 1.4 s for an outside-Applications helper (for example a login-item agent) to be respawned by launchd or its parent. If the app returns by itself it is not launched again, avoiding a duplicate copy.

### Changed

- **No hard-coded app list.** Candidate apps for spacing and hiding now come from the live inventory (plus pinned, hidden and previously known bundles) instead of a list of apps known to the build machine. Without Accessibility, candidates come from a generic heuristic only (running third-party apps in `/Applications` or `~/Applications` with `LSUIElement` or accessory activation policy).
- **Spacing restarts only real owners.** With Accessibility granted, only third-party apps that actually own menu bar items are relaunched; each bundle is restarted once regardless of how many icons it publishes, and all participants are restarted in parallel. Apps hidden by the user stay in the participant list. Apple's weather and input-menu agents are still never restarted.
- **Restart timing.** The app waits for a new PID and a 700 ms settle period before reporting success, and reports failed apps honestly (`已写入设置，但 N 个应用未能自动重启`).
- **Fallback hiding still works.** Without Accessibility, spacing and hiding remain available, but only the "MenuBar Studio is in `/Applications`" safety check can run; the other blockers require the inventory.
- Hiding is now released rather than applied when the allow-list cannot safely represent the visible menu bar items.
- Updated UI copy on the spacing page, hide page, sidebar and About page to describe Accessibility and the new safety behaviour.
- **Requires macOS 27.** `LSMinimumSystemVersion` is now `27.0` and the build target is `arm64-apple-macos27.0`; 1.0.x declared macOS 14.0 as the minimum in `Info.plist` (hiding already required macOS 27). The build script remains arm64-only.

The Accessibility card in 1.1.0 followed the earlier prompt-based grant flow (a system alert plus a per-app switch, as it behaved on earlier macOS builds). macOS 27.3 requires the manual add + 覆盖系统保护 flow described in 1.1.1.

## [1.0.1] - 2026-12-17

### Changed

- **Spacing slider range narrowed from −8…+16 pt to 0…+16 pt.** Negative values are accepted by macOS but clamped to 0 for the variable-length status items real apps use, so the negative positions were effectively identical to 0. Slider text, ticks and the preview formula were updated to match.
- **Weather and input-menu agents are no longer restarted when spacing changes.** They are managed by launchd, which throttles repeated restarts to roughly 10 seconds; restarting them made rapid spacing changes slow and produced spurious failure reports. Their spacing stays under system control.

### Fixed

- Leftover negative or otherwise out-of-range values for `NSStatusItemSpacing` / `NSStatusItemSelectionPadding` from older versions are rewritten to the clamped, effective value on launch, and stored initial values are clamped to the supported range.
- Rapid consecutive spacing adjustments in 1.0.0 no longer take about 10 seconds or report a false "1 app could not be restarted" failure caused by launchd throttling system agents.

## [1.0.0] - 2026-12-17

### Added

- Initial release: a native menu bar utility built with SwiftUI + AppKit, with no third-party dependencies, no network access and no analytics. `Info.plist` allowed macOS 14.0 as the minimum, while hiding required macOS 27.
- **Icon spacing:** live preview slider and `NSStatusItemSelectionPadding` control, auto-apply on release, manual `立即应用`, `自动应用` toggle, `恢复初始值`, and per-app exclusion from restarts. Values are written to the per-host `NSStatusItemSpacing` / `NSStatusItemSelectionPadding` preferences and running third-party menu bar apps are relaunched to adopt them.
- **Hide icons:** 9 built-in system items via macOS 27 system item identifiers, 4 system component groups (Weather, input menu, other Control Center items, legacy system menu extras) and third-party apps, hidden per app, with `全部显示` and automatic release on quit.
- Hiding uses the macOS 27 assessment-mode menu bar visibility restriction (`MBAssessmentModeConfiguration` / `MBAssessmentModeAssertion` in `MenuBarClientCore.framework`), loaded dynamically through an Objective-C shim, plus the undocumented `MBSystemItemIdentifier` IDs.
- Menu bar status item (left-click toggles the window; right-click menu), persistent settings, and an About page with live status.
- Ad-hoc signed, not notarized.

The 1.0.0 spacing slider covered −8…+16 pt and could restart Weather and the input menu; both behaviours changed in 1.0.1. Hiding has always depended on undocumented private APIs and is not App Store eligible.
