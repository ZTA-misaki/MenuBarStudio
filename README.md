# MenuBar Studio · 菜单栏工坊

[English](README.md) · [简体中文](README.zh-CN.md)

**A native macOS 27 menu bar manager: tune icon spacing with live preview, and hide the menu bar items you don't need.**

![MenuBar Studio — icon spacing page](docs/screenshots/spacing.jpg)

MenuBar Studio (菜单栏工坊) is a small, local-first utility for macOS 27. It does two things:

- **Icon spacing** — two sliders (0–16 pt) adjust the gap between third-party menu bar icons and the padding around them, with a live preview. Releasing a slider writes the preference and relaunches the apps that actually own menu bar items so macOS picks up the new value.
- **Hide icons** — hide 9 built-in system items, 4 groups of system-provided extras, or every menu bar icon of a third-party app. "Show All" or quitting the app restores everything.

It is written in SwiftUI and AppKit, has no third-party dependencies, makes no network requests and collects no analytics. The project is open source under the [MIT License](LICENSE).

> **Version 1.2.2.** The interface is available in Simplified Chinese, English, Japanese, Korean and Russian. This README is in English and [Simplified Chinese](README.zh-CN.md); the other docs are in English. See [CHANGELOG.md](CHANGELOG.md) for the full history.

## What's new in 1.2.2

Version 1.2.2 finishes the five-language work: the non-Chinese permission cards no longer show any Chinese system labels.

- **Fully localised permission guide.** The six permission-flow strings in English, Japanese, Korean and Russian now use the real macOS 27.3 System Settings names for that language — no Chinese labels, no “Chinese UI” notes and no Chinese parentheses. Examples: English “System & App Protection Override” / “Override System Protections” / “Recently Requested” / “Choose App…”; Japanese 「システムとアプリの保護の上書き」 / 「システム保護を上書き」 / 「最近の要求」 / 「アプリを選択…」; Korean “시스템 및 앱 보호 기능 오버라이드” / “시스템 보호 기능 오버라이드” / “최근 요청” / “앱 선택…”; Russian «Обход защиты системы и приложений» / «Обойти защиту системы» / «Недавно запрошено» / «Выбрать приложение…». Simplified Chinese keeps the Chinese labels. The About → 权限与隐私 paragraph is fully localised too.
- **Real macOS names, cross-checked.** Labels were taken from the installed macOS 27.3 `SecurityPrivacyExtension` localisation table and checked against Apple's localized support article for each language ([en-us](https://support.apple.com/en-us/149699), [ja-jp](https://support.apple.com/ja-jp/149699), [ko-kr](https://support.apple.com/ko-kr/149699), [ru-ru](https://support.apple.com/ru-ru/149699)). The four-language montage is in [Screenshots](#screenshots) (`permission-card-languages.png`).
- **Stricter translation checks.** `Scripts/check_localization.py` now requires every en/ko/ru translation value to contain **zero** Han characters and **zero** CJK punctuation; Japanese may use kanji, kana and Japanese punctuation but is rejected if any Chinese system label or note remains. All five 210-key tables pass.

## What's new in 1.2.1

Version 1.2.1 fixed real mouse clicks on the **Icon Spacing** page's permission-card buttons, which 1.2.0 had left broken. The decorative `MenuBarPreview` below the card drew oversized blurred glow circles and a shadow whose hit-test area overflowed over the card despite `.clipShape`; marking it `.allowsHitTesting(false)` lets real clicks reach both buttons. The Hide page was unaffected, and `AXPress` worked even in 1.2.0 — which is why automation missed it.

With a real click, **重新检查** runs and shows the timestamped feedback, and **打开授权设置…** opens System Settings on the `系统与 App 保护覆盖` pane (settings process after ~0.2 s; pane title confirmed once loaded, ~1.5–2.6 s) with the `已打开…` note visible. A `FirstClickWindow` activates the window before dispatching an inactive first mouse-down, and the activation notification from the same click no longer overwrites the `已打开…` note. The 1.2.0 prompt-API removal is kept. See [Verification](#verification).

## What's new in 1.2.0

Version 1.2.0 adds a five-language interface and removes the blocking prompt-API delay from the Accessibility button.

- **Five languages.** The whole UI now speaks **简体中文, English, 日本語, 한국어 and Русский** (app names: 菜单栏工坊 / MenuBar Studio / メニューバー工房 / 메뉴바 스튜디오 / MenuBar Studio; see [the five-language comparison](docs/screenshots/languages.png)). On first launch the app picks the first supported language from your macOS preferred languages and falls back to Simplified Chinese; your choice is saved as `appLanguage` and restored next launch.
- **One persistent switcher, top-right only.** A segmented control with a globe, a localised `语言设置 / Language Settings` label and all five native language names is pinned above every page. One click applies immediately — no restart — and switches the sidebar, pages, window title, menus, tooltips, system-item names, preview strip, permission card and dynamic status/feedback. It is the **only** language setting: there is no language entry in the sidebar (管理 lists only icon spacing and hide icons), no separate language page and no language menu item.
- **Dynamic messages re-render.** Apply notes, permission feedback and hiding blockers are now derived from the current language instead of being stored as fixed strings: feedback produced in one language appears in the new language after a switch. The macOS 27.3 system labels in the permission guide and the About → 权限与隐私 paragraph are localised too: 1.2.0 initially kept the Chinese labels in parentheses for reference, and 1.2.2 replaced them with the real macOS names for each language (see [What's new in 1.2.2](#whats-new-in-122)).
- **Accessibility prompt-API delay removed.** 1.1.1 still called `AXIsProcessTrustedWithOptions(prompt: true)` before opening Settings. On macOS 27.3 that call can block for ~8–10 s and open the wrong (General) pane. 1.2.0 removes the prompt call: the button only opens the `系统与 App 保护覆盖` pane directly. Direct opening was verified via the Accessibility action (`AXPress`) at about 1.7 s. **Real mouse clicks on the Spacing page were still intercepted by the preview's hit-test area in 1.2.0** — a separate bug, fixed in 1.2.1 (real click: ~0.2 s).

## What's new in 1.1.1

macOS 27.3 no longer shows the old Accessibility prompt and does not add the app to the permission list by itself, so the 1.1.0 card looked dead. Version 1.1.1 added the manual **+ → 覆盖系统保护** flow (not 选择 Apps), removed the separate Settings button and made **重新检查** always report a visible, timestamped result; **打开授权设置…** opens the right pane. A grant is noticed within about 1–2 s with no restart.

**Known issue in 1.1.1, fixed in 1.2.0 and completed in 1.2.1:** the primary button still called the blocking prompt API (~8–10 s, wrong General pane), and real mouse clicks on the Spacing card were still intercepted by the decorative preview until 1.2.1 — see [What's new in 1.2.1](#whats-new-in-121) and the complete instructions under [First-run Accessibility permission](#first-run-accessibility-permission). The 1.1.0 and 1.1.1 changes are kept below for history.

## What's new in 1.1.0

Version 1.1.0 replaced the hard-coded app list with a live, per-Mac Accessibility inventory (`MenuBarInventory`) that learns which apps own menu bar items on this Mac (including multi-icon apps and apps outside `/Applications`), added safety blockers that pause hiding when the visible menu bar cannot be represented safely, and made spacing restarts target only real third-party owners (one restart per app, parallel, with a short respawn grace; Apple's weather and input-menu agents are never restarted). Without Accessibility the app runs in a **limited fallback mode** — see [First-run Accessibility permission](#first-run-accessibility-permission).

## Features

### Languages

- **Five languages, switcher top-right only.** 简体中文 · English · 日本語 · 한국어 · Русский — all five native names are shown in a segmented control (globe + localised `语言设置 / Language Settings` label; active pill in the accent gradient) pinned above the Spacing, Hide and About pages and always visible. The app name is localised too (メニューバー工房 in Japanese, 메뉴바 스튜디오 in Korean). There is **no** language entry in the sidebar, no separate language page and no language item in the app menu or menu bar menu; 管理 lists only 图标间距 and 隐藏图标.
- **Instant, persistent and comprehensive.** One click switches everything in place — window title, sidebar, page text, system-item names/details, preview strip, permission card and feedback, menus, tooltips and all dynamic status notes — without a restart, and saves `appLanguage`. The default is the first supported language from macOS preferred languages, else Simplified Chinese. Labels quoted in this README are from the Chinese interface; in English, Japanese, Korean and Russian the entire interface — including the permission guide's macOS 27.3 System Settings names and the About → 权限与隐私 paragraph — is target-language only, with no Chinese labels or notes.

### Icon spacing

- Two independent sliders, both **0–16 pt**: 图标间距 maps to `NSStatusItemSpacing` and 选中边距 to `NSStatusItemSelectionPadding`.
- **Drag to preview, release to apply.** The preview strip and the numeric readout update while you drag; releasing the slider applies immediately (the full write-and-relaunch round takes about 1–2 s; 1.5 s was measured for 4 apps in the final build). An **自动应用** toggle switches to manual **立即应用** instead.
- **Reset to initial values** — the values present when the app first ran.
- **Choose participants.** The `随间距重启的应用` chips list running third-party apps that own menu bar items; apps with several icons show a count (`×N`) and are still restarted only once. Click a chip to exclude an app from restarts.
- **Only real owners are restarted.** Apple system icons keep their fixed spacing; Weather and the input menu are managed by the system and are not automatically restarted.

### Hide icons

- **9 system items** through macOS 27 system item identifiers: Battery, Bluetooth, Clock, Display, Keyboard, Sound, Wi‑Fi, Screen Mirroring and Control Center.
- **4 system component groups** hidden by bundle: Weather, input menu, other Control Center items (Focus, Now Playing, …) and legacy system menu extras (Time Machine, VPN, …).
- **Third-party apps** discovered from the live inventory, plus an **添加其他应用…** picker to search all running apps. Hiding is per app: every icon of that app disappears together.
- **Immediate effect; one-click restore.** Switches apply right away; **全部显示** restores everything. Settings are kept across launches, and saved hidden items are re-applied about 0.65 s after launch.
- **Exit restores everything.** The restriction is held only while MenuBar Studio is running; quitting releases it. There is no background daemon.

### Discovery, safety and recovery

- **Inventory summary.** With Accessibility granted, the Hide page shows e.g. `已识别 N 个应用 · M 个菜单栏图标`; tiles show `运行中 · N 个图标`, and the spacing chips show `×N`.
- **Known-bundle cache.** Menu bar owners (bundle IDs) and item counts are remembered locally so an app that is momentarily missing while it relaunches does not drop out of the candidate list. Once Accessibility is granted, stale entries for running, readable apps that no longer publish items are pruned.
- **Outside-Applications protection.** macOS 27 hides apps running from outside the allowed system locations even when their bundle is allow-listed. MenuBar Studio detects visible apps in that situation (when Accessibility is granted) and pauses hiding with an explanation; an outside app that you explicitly mark hidden is allowed.
- **Honest failure reporting.** If an app cannot be relaunched, the spacing UI says how many failed and suggests reopening them manually or retrying on the next change.
- **Menu bar icon.** The app lives in the menu bar: left-click toggles the window, right-click offers Open, Restore hidden icons (when hiding is active) and Quit.

## Screenshots

All screenshots were captured on macOS 27.3. `spacing.jpg`, `about.jpg` and `hide-permission.jpg` show the 1.2.0 layout (identical appearance in 1.2.1/1.2.2; Chinese interface, with the top-right language switcher); `languages.png` shows the Spacing page in all five languages (1.2.0); `permission-card-languages.png` is the 1.2.2 four-language permission-card montage; `hide.jpg` and the menu bar comparison strips are earlier 1.0.x captures. In particular, `hide.jpg` shows the old app-list layout without the Accessibility card or per-app icon counts (see [First-run Accessibility permission](#first-run-accessibility-permission)).

**The top-right language switcher and the same page in all five languages (1.2.0; unchanged in 1.2.1/1.2.2):**

![The Spacing page in Simplified Chinese, English, Japanese, Korean and Russian](docs/screenshots/languages.png)

**The permission card in English, 日本語, 한국어 and Русский (1.2.2 — fully localised, no Chinese labels):**

![Permission card in English, Japanese, Korean and Russian](docs/screenshots/permission-card-languages.png)

**First run — the Accessibility permission card on the Hide page (1.2.0 layout, Chinese UI; unchanged in 1.2.1/1.2.2):**

![Accessibility permission card on the Hide page](docs/screenshots/hide-permission.jpg)

**Hide icons page** — earlier 1.0.x capture showing the app list; the current app adds the permission card and per-app icon counts:

![Hide icons page](docs/screenshots/hide.jpg)

**About page (1.2.0 layout; unchanged in 1.2.1/1.2.2):**

![About page](docs/screenshots/about.jpg)

**Real menu bar — hiding works per app and per system item** (battery, clock, input menu and State's icons are hidden; other icons and MenuBar Studio's own icon remain):

![Menu bar before and after hiding](docs/screenshots/menubar-hide-compare.png)

**Real menu bar at 0, 3 and 6 pt** (same icons, same layout; earlier capture):

![Icon spacing comparison at 0, 3 and 6 pt](docs/screenshots/menubar-spacing-compare.png)

**Overflow at larger spacing.** With that machine's roughly 14 visible icons, 0–6 pt kept every icon visible; from 7 pt macOS started folding icons behind a `≪` indicator. The layout still changed at every step:

![Overflow indicator at 6, 7 and 16 pt](docs/screenshots/menubar-overflow.png)

> The blue/purple privacy indicator in some captures is drawn by macOS while recording the screen, not by MenuBar Studio. The overflow threshold depends on how many icons you have; it is not a fixed limit.

## Requirements

- **macOS 27** — tested on macOS 27.3. Hiding relies on a macOS 27 menu bar visibility mechanism; macOS 26 and earlier are not supported.
- **Apple Silicon (arm64)** — the build targets `arm64-apple-macos27.0`; Intel Macs are not supported by the current build script.
- **Accessibility permission** for full automatic discovery and safety checks ([details below](#first-run-accessibility-permission)). Spacing and hiding still work in a limited fallback mode without it.
- **To build from source:** macOS 27, Apple Silicon and the Xcode Command Line Tools (tested with Swift 6.4.4 and Apple clang 21). No Xcode project and no third-party packages are needed.

Windows and Linux are not supported.

## Installation

### From a release

Prebuilt apps are attached to this repository's **Releases** page. Releases are builds of this source, ad-hoc signed and **not notarized** — treat them like any other unnotarized open-source binary.

1. Download the latest release archive and unzip it.
2. Drag **MenuBar Studio.app** into `/Applications`. Please run it from `/Applications`: macOS 27 hides apps from other locations while hiding is active, and MenuBar Studio pauses hiding if it is running from elsewhere.
3. Open it. On first launch macOS may say the developer cannot be verified. Right-click (Control-click) the app → **Open**, then confirm. If the download is quarantined, you can instead clear the attribute:

   ```bash
   xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"
   ```

4. A slider icon appears in the menu bar, and the window opens. Continue with [First-run Accessibility permission](#first-run-accessibility-permission).

Only download release artifacts from this repository. Building from source is described [below](#building-from-source).

### Build from source

```bash
# macOS 27 + Xcode Command Line Tools, Apple Silicon
./Scripts/build.sh        # → dist/MenuBar Studio.app
./Scripts/install.sh      # build, quit a running copy, install to /Applications, launch
```

See [Building from source](#building-from-source) for prerequisites, outputs and icon regeneration.

## First-run Accessibility permission

MenuBar Studio uses macOS Accessibility to ask each running app for its **extras menu bar** (`AXExtrasMenuBar`) — the list of menu bar items that app publishes. This is the public API used by menu bar managers such as Ice and Thaw, and it is the only public way to find out which apps own menu bar items on an arbitrary Mac.

**What is read:** only each running app's `AXExtrasMenuBar` and the number of children it has. When that attribute is missing, the app checks whether the app exposes an Accessibility role at all, to tell "has no menu bar" apart from "refuses Accessibility". MenuBar Studio never reads window contents, keystrokes, screen contents or the clipboard. The permission is used read-only.

**Why it is needed:** to list the apps that actually own menu bar items on this Mac, count icons per app, restart only real owners when spacing changes, and detect the cases where hiding would affect icons you wanted to keep.

**How to grant it (macOS 27.3):** macOS 27.3 no longer shows the old "Open System Settings / Deny" alert, and the app is not added to the permission list automatically. Accessibility is granted under **System Settings → Privacy & Security → System & App Protection Override** (Simplified Chinese: **系统与 App 保护覆盖**). There is no per-app switch for this list. On first launch, both the spacing and hide pages show an amber card — `开启「辅助功能」，自动识别这台 Mac 上的全部菜单栏应用` — with a numbered guide and two buttons:

- **打开授权设置…** — opens the permission pane directly. It does not call the system prompt API or register a request, so the app may not appear under **Recently Requested** — use **+ → 选择 App…** if it is not listed.
- **重新检查** — checks again and shows a visible result in the card (timestamped when no grant is seen).

Follow the four steps on the card:

1. Press **打开授权设置…**. In 「隐私与安全性 → 系统与 App 保护覆盖」, click **+** at the lower left of the list.
2. Choose **菜单栏工坊 / MenuBar Studio** under **最近请求 / Recently Requested** if it is listed; otherwise choose **选择 App… / Choose App…** and pick it from **应用程序 / Applications**.
3. In the dialog choose **覆盖系统保护 / Override System Protections** — **not** **选择 Apps / Choose Apps** (that grants only limited access). Confirm the five warnings → **允许系统与 App 保护覆盖 / Allow System & App Protection Override** → enter your Mac password → **修改设置 / Modify Settings**.
4. Return to the MenuBar Studio window. The grant is noticed within about 1–2 s, the inventory loads automatically, and no restart is needed.

The whole guide is localised: English, Japanese, Korean and Russian use the real macOS 27.3 System Settings names for that language and contain no Chinese labels or notes (1.2.2); the About → 权限与隐私 paragraph is fully localised too. The button opens the pane directly and does not call the system prompt API; real mouse clicks on the Spacing page card have reached the buttons since 1.2.1 — see [What's new in 1.2.2](#whats-new-in-122), [What's new in 1.2.1](#whats-new-in-121) and [What's new in 1.2.0](#whats-new-in-120).

While permission is missing, the card keeps a feedback line: **重新检查** reports e.g. `尚未检测到授权（HH:mm:ss 检查）…`, and returning to the app refreshes it. If you accidentally chose **选择 Apps**, remove the entry with **−** and add it again with **覆盖系统保护**. Once the grant is detected, the card disappears and the Hide page shows `已识别 N 个应用 · M 个菜单栏图标`; the About page shows `辅助功能 已授权`. If permission is later revoked, the app returns to fallback mode and the card comes back. The first-run card on the Hide page is shown in [Screenshots](#screenshots) (`docs/screenshots/hide-permission.jpg`).

**Rebuilding or replacing the app.** Builds are ad-hoc signed, so macOS identifies the app by its ad-hoc code requirement. If you rebuild from source or install a new release over the old copy, macOS may treat it as a different app and the existing grant may no longer apply. If the permission card returns, remove any stale entry with **−** and add the new build again with **+** and **覆盖系统保护** (or re-enable it, if your macOS build shows a switch).

**Without Accessibility (limited fallback mode):** the app guesses candidates with a generic heuristic — running third-party apps in `/Applications` or `~/Applications` that declare `LSUIElement` or use the accessory activation policy. There are no hard-coded app names. The guess can be incomplete and can include background apps that have no visible icon (for example Mos on the test machine). Spacing and hiding still work, but:

- the app cannot verify which apps really own icons, so it may restart a non-owner or miss an owner;
- the safety checks for unidentifiable items, visible apps outside `/Applications`, and unreadable outside apps **only run once Accessibility is granted**. In fallback mode, only the check that MenuBar Studio itself is in `/Applications` runs. An outside-Applications app can therefore be hidden by macOS without warning.

Grant Accessibility if you want the cross-app safety guarantees. If you prefer not to, keep menu bar apps in `/Applications` and try spacing or hiding on a small set first.

## How it works

- **Spacing** works by writing the per-host global preferences `NSStatusItemSpacing` and `NSStatusItemSelectionPadding` (ByHost domain, the same keys as `defaults -currentHost write -globalDomain …`). AppKit reads them when a status item is created, so running apps have to be relaunched to adopt a new value. MenuBar Studio sends `SIGTERM` to the participating third-party owners in parallel and waits for them to exit. Before relaunching it waits briefly — 300 ms for apps in `/Applications`, 1.4 s for apps outside — to see whether launchd or a parent app has already respawned the app; if it has, it is not launched again. Otherwise it is relaunched with `open -g -a` (falling back to `open -g -b <bundle-id>`), after which the app waits for a new PID and a 700 ms settle period and reports how many succeeded and how long it took. Apps are restarted once per bundle ID, no matter how many icons they publish.
- **Hiding** uses the macOS 27 menu bar visibility restriction — the mechanism behind assessment mode — exposed by the private framework `MenuBarClientCore.framework` (`MBAssessmentModeConfiguration` / `MBAssessmentModeAssertion`), loaded dynamically at runtime in `VisibilityShim.m`. MenuBar Studio passes the system item IDs `0..<64` minus the hidden ones, plus an allow-list of bundle IDs: all running apps, its own bundle, pinned apps, current candidates and the known system extras, minus the hidden bundles. The assertion is held only while the app runs; **全部显示** or quitting releases it.
- **Safety** is evaluated before every activation. When any blocker applies, the app releases any existing assertion, keeps all icons visible, shows `隐藏暂未生效 · N 项待处理` with the reasons, and re-evaluates when hiding selections, running apps, the inventory or permission change. See [Compatibility and limitations](#compatibility-and-limitations) and [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#hiding-is-paused-hidden-not-in-effect).
- **Fallback mode** uses only `NSWorkspace.runningApplications`, each app's `Info.plist` and activation policy; it never consults a fixed list of app names.
- **Languages** are five bundled JSON tables in `Resources/Localization/` (210 keys each, keyed by the original Simplified Chinese UI string; missing entries fall back to Chinese, then to the key). The top-right switcher updates `AppModel.language`, posts an AppKit notification for menus/title/tooltips and rebuilds the page subtree with `.id(model.language)`; dynamic notes are derived from the current language, so status produced before a switch re-renders. See [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md#11-localization).

A fuller description — data model, pipeline, threading, timeouts, persistence keys and the negative-spacing research — is in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Compatibility and limitations

MenuBar Studio is intentionally narrow: one OS version, one architecture, two jobs. Please read these before installing.

- **macOS 27 only; Apple Silicon only.** Tested on macOS 27.3 on Apple Silicon. No Intel build, no support for older macOS.
- **Accessibility is added manually on macOS 27.3.** The old system prompt is no longer shown and the app does not appear in the permission list until you add it. Go to **System Settings → Privacy & Security → System & App Protection Override** (**系统与 App 保护覆盖**), click **+**, choose **菜单栏工坊**, and choose **覆盖系统保护 / Override System Protections** — not **选择 Apps / Choose Apps**, which grants only limited access. See [First-run Accessibility permission](#first-run-accessibility-permission).
- **Private, undocumented API.** Hiding depends on `MenuBarClientCore.framework` and on the numeric `MBSystemItemIdentifier` IDs. Apple may change or remove them in a future macOS release. The framework is loaded at runtime; if it or the expected classes/selectors are missing, hiding reports `当前 macOS 版本不支持菜单栏可见性接口（需要 macOS 27）` instead of crashing, and spacing still works. System item IDs may also map differently in a future release.
- **Not notarized, ad-hoc signed, not App Store eligible.** The app is signed ad-hoc for local use. First launch after download may require the Gatekeeper steps above. Because the signature is ad-hoc, replacing or rebuilding the app may require granting Accessibility again (see [First-run Accessibility permission](#first-run-accessibility-permission)). There is no installer package, no update checker and no auto-update.
- **Languages.** The interface is available in Simplified Chinese, English, Japanese, Korean and Russian. Labels quoted in this README are from the Chinese interface; the two READMEs are English and Simplified Chinese, and the other docs are English only. Translations are bundled JSON tables (210 keys each); a missing entry falls back to Simplified Chinese, then to the key itself. In English, Japanese, Korean and Russian the permission guide and About paragraph contain no Chinese labels — they use the real macOS 27.3 System Settings names for that language, taken from the installed system localisation table and cross-checked against Apple's localized support pages. Translations have not been reviewed by native speakers. Source comments are in English.
- **Hiding is per app, not per icon.** All icons of an app are hidden together; the 9 built-in system items and 4 system component groups can be selected individually. The `N 项` counters count selected entries, not icons.
- **Hiding only lasts while MenuBar Studio runs.** There is no background agent; quitting restores every icon and system behaviour. Hidden selections are re-applied when you launch the app again.
- **Hiding side effects.** While the restriction is active, clicking Notification Center in the clock and the microphone/camera indicators may be affected — this is macOS behaviour. Hiding the Clock item removes the date and time. Quitting MenuBar Studio restores all of it.
- **Spacing affects third-party icons only.** On macOS 27 the system icons (Wi‑Fi, battery, Control Center, clock, …) keep system-defined spacing. Weather and the input menu are system-managed and are not restarted, so their spacing stays as last launched. The slider range is **0–16 pt**; negative values are not offered (see below).
- **Negative spacing is not a missing feature.** On macOS 27, negative `NSStatusItemSpacing` values are honoured by fixed-width, image-only status items but clamped to 0 for variable-length status items — what real menu bar apps use. `-8 pt` and `0 pt` were pixel-identical on real apps. The slider was narrowed to 0–16 in 1.0.1, and leftover out-of-range values are rewritten on launch. Details and measurements: [docs/TESTING.md](docs/TESTING.md#2-negative-spacing-investigation).
- **Overflow at large spacing.** With many icons, a larger spacing can make macOS fold items behind a `≪` indicator. On the test machine with about 14 visible icons, 0–6 pt kept everything visible and 7 pt and above folded icons. The threshold depends on your icon count and layout; lower the spacing or hide a few icons.
- **Spacing restarts apps.** Relaunching can briefly flicker the menu bar and re-initialise the app (for example a VPN client). Exclude an app from the chips, or turn off **自动应用**, if that matters to you.
- **Apps outside `/Applications` need care.** With Accessibility granted, a visible app running from outside `/Applications` (including `~/Applications` and helpers in `Application Support`) pauses hiding with an explanation. Move it to `/Applications` and reopen, quit it, or explicitly mark it hidden. MenuBar Studio itself must run from `/Applications`. Hidden apps outside `/Applications` are allowed. If an app's menu bar cannot be read (Accessibility refused or timed out) and it runs outside `/Applications`, hiding pauses as well.
- **Some apps cannot be inventoried.** Apps that refuse Accessibility are not listed as menu bar owners in the live inventory; use **添加其他应用…** to add them manually. Their icon count is unknown, and if they run outside `/Applications` they trigger a hiding blocker.
- **Not every Mac has been tested.** The inventory and safety logic is designed for arbitrary Macs and was exercised with a simulated inventory snapshot; the live `AXExtrasMenuBar` scan itself could not be exercised end-to-end on the build machine because granting Accessibility on macOS 27.3 requires the user's Mac password and five confirmation dialogs, and the permission remained ungranted during testing. The 1.2.0 localisation pass switched through all five languages and checked the pages listed under [Verification](#verification); it did not inspect every page in every language exhaustively. The 1.2.1 real-mouse checks ran with the Spacing window active and key; the inactive-first-click path (`FirstClickWindow`) could not be automated here and is code-reviewed only. The 1.2.2 pass switched through all five languages and checked that the permission card's rendered text has no Chinese in en/ko/ru; Japanese uses the official Japanese labels. The permission UI flow, fallback path and all live spacing, hiding and restart behaviour were verified on macOS 27.3. See [Verification](#verification) and [docs/TESTING.md](docs/TESTING.md) for exactly what was and was not exercised. No claim is made that results are identical on every Mac. There is no automated test suite or CI; [docs/TESTING.md](docs/TESTING.md) is the checklist and evidence record.

## Privacy

MenuBar Studio is local-only by design.

- **No network.** There is no networking code, no telemetry, no analytics, no crash reporting and no update check. The app ships no network entitlement.
- **No screen recording, input monitoring or Full Disk Access.** Accessibility is the only permission the app requests. It is used read-only to read other apps' `AXExtrasMenuBar` and icon counts, and to check whether an app exposes an Accessibility role. The app never reads window contents, keystrokes, screen contents or the clipboard.
- **Everything stays on this Mac.** The menu bar inventory is never uploaded or shared. Settings live in the app's `UserDefaults` (`com.zta.MenuBarStudio`): hidden system IDs and bundle IDs, spacing exclusions, pinned apps, `autoApply`, the initial values, the cached bundle IDs and per-app item counts, and the interface language (`appLanguage`). Interface translations are bundled JSON files; the app never fetches language data. Item titles are not stored. The app also writes the two host-level spacing preferences and (via AppKit) its window frame.
- **Releasing control.** Quitting the app invalidates the hiding assertion and releases all hidden icons. "全部显示" does the same without quitting.
- **What it runs.** The only helper process is `/usr/bin/open` (to relaunch apps), plus `SIGTERM`/`SIGKILL` to apps it is restarting. It opens the Accessibility permission pane in System Settings when you press **打开授权设置…**. The app cannot grant itself Accessibility. There is no background daemon.
- **Your own review.** The code is small and has no third-party dependencies; `Sources/` is the complete implementation. Security notes are in [SECURITY.md](SECURITY.md); removing local data is covered in [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#restore-defaults-and-uninstall).

## Verification

Verified on one Apple Silicon Mac running macOS 27.3, with about 14 visible menu bar items (including multi-icon apps such as Stats and State), in fallback mode. Version 1.2.2 re-localises the non-Chinese permission guide; 1.2.1 fixed real mouse clicks on the Spacing permission card; 1.2.0 added localisation and removed the prompt-API call; the spacing, probe, hiding and simulated-inventory evidence below was gathered on 1.1.0 builds, while the permission-card, localisation and click checks were done on 1.1.1–1.2.2. Summary:

- **Permission-guide localisation (1.2.2, live).** Switched through all five languages via the top-right pills. The rendered permission card's accessibility text contains **0 Han characters and 0 CJK punctuation in English, Korean and Russian**; Japanese shows the official Japanese labels and no Chinese system labels or notes; Simplified Chinese still shows the Chinese labels. The About → 权限与隐私 paragraph is fully target-language in the four non-Chinese languages. Labels were taken from the installed macOS 27.3 `SecurityPrivacyExtension` localisation table and checked against Apple's localized support article for each language. Four-language montage: `permission-card-languages.png`. `python3 Scripts/check_localization.py` also passes: 5×210 keys, identical key sets, matching placeholder multisets, no empty values, no stray `%`, zero Han/CJK punctuation in en/ko/ru, and no forbidden Chinese labels in Japanese.
- **Real-mouse clicks (1.2.1, live).** With the Spacing window active and key, a real click at the centre of **重新检查** ran the action and showed the timestamped `尚未检测到授权（… 检查）` feedback; a real click on **打开授权设置…** ran the action, opened System Settings on the `系统与 App 保护覆盖` pane (settings process after ~0.2 s; pane title confirmed after loading, ~1.5–2.6 s), and showed the `已打开「系统与 App 保护覆盖」页面…` note (kept ~1.2 s; the activation notification did not overwrite it). The bug was the decorative preview's oversized glow/shadow hit area overlapping the card; `AXPress` bypassed it and the Hide page (no preview) was unaffected. Inactive-first-click is handled by `FirstClickWindow` but was not separately automated.
- **Prompt-API delay (1.2.0, re-checked).** 1.2.0 removed `AXIsProcessTrustedWithOptions(prompt: true)` from the click path; direct pane opening was verified via the Accessibility action (`AXPress`) at about **1.7 s**. 1.1.1's prompt call could block ~8–10 s and open the General pane. Real mouse clicks on the Spacing page were still intercepted in 1.2.0 (separate hit-test bug, fixed in 1.2.1).
- **Languages (1.2.0, live).** Switched 简体中文 → English → 日本語 → 한국어 → Русский → English through the top-right pills. Window title, sidebar, Spacing/Hide/About pages, system-item names, preview strip and permission card/feedback switched immediately without a restart; the switcher stayed visible on all three pages and `管理` listed only Spacing and Hide. Re-check feedback produced in Russian re-rendered in English after switching; English persisted across relaunch (`appLanguage=en`); fresh defaults fell back to Chinese on the zh test Mac. Not every page × language was inspected exhaustively.
- **Permission flow (1.1.1, live).** UI automation and system logs confirmed that on macOS 27.3 the old prompt is suppressed (`display=forceShow` → `phase=notEntitled` → `phase=recentlyDenied via=bundle`) and the app is not added to the permission list by itself. **打开授权设置…** opens System Settings at the `系统与 App 保护覆盖` pane; **重新检查** shows a timestamped amber feedback line (`尚未检测到授权（HH:mm:ss 检查）…`); returning to the app refreshes that feedback. Actual granting — **+**, **覆盖系统保护**, five warnings, password — was not performed, so the grant transition and the live inventory remain unverified (see below).
- **Spacing 0 → 16 via the real UI.** All 17 steps applied to the 3 third-party owners in about 1.1 s each, with no failures (the sweep ran on a build before the final respawn grace was added; a final-build check with 4 participating apps measured about 1.5 s). In 3024 px-wide screenshots, the left edge of the fixed `RAM` label moved monotonically left at every step, from x = 1946 px at 0 pt to 1833 px at 16 pt: every step produced a distinct real layout. 0–6 pt kept all icons visible; 7 pt and above showed `≪`. (Threshold depends on the icon count.)
- **Negative-spacing probe.** Fixed-width image-only status items responded linearly from −20 to +32 pt (center distance 28 / 44 / 52 px at −8 / 0 / +4); variable-length text items — what real apps use — measured 92 / 92 / 100 px: negative values are clamped to 0. This is why the slider starts at 0.
- **Synthetic `Aurora Probe.app`** (LSUIElement, `/Applications`, 3 `NSStatusItem`s; removed afterwards): fallback listed it as one app; one spacing restart changed its PID while all 3 icons stayed; hiding it together with Stats removed all 3 icons; the hidden state survived later spacing restarts.
- **Simulated inventory (test-only build, not shipped; deleted afterwards).** A snapshot with Stats = 7, State = 2, Clash = 1, a simulated outside-Applications app with 3 icons and an optional unnameable item verified count display and summary text, exclusion of a non-owner from spacing participants, spacing applying to 3 owners, the amber `隐藏暂未生效` blocker state and its messages, and that marking the outside app hidden lets hiding proceed.
- **Live hiding and restarts (fallback mode).** Hiding system items, combined selections, multi-icon apps and manually added apps; restore-on-quit; re-apply on relaunch; spacing reset; menu bar icon behaviour — see [docs/TESTING.md](docs/TESTING.md#5-live-hide-reveal-and-restart-behaviour).
- **Not live-verified:** the actual Accessibility grant and the real `AXExtrasMenuBar` enumeration against third-party apps. Granting on macOS 27.3 requires the user's Mac password and confirming five warnings; we did not change permissions, and the permission remained ungranted on the build machine (the earlier `tccutil reset` diagnosis did not help and did not add the app). The simulated snapshot above exercised the aggregation and safety logic; the scan itself was not run against real apps. The AX scan follows the public API used by Ice/Thaw and handles timeouts and refused apps; [docs/TESTING.md](docs/TESTING.md#6-accessibility-inventory-path-what-is-and-is-not-verified) lists exactly what to check once you grant permission.

Full evidence, tables, the mock approach, a repeatable manual checklist and cleanup commands are in **[docs/TESTING.md](docs/TESTING.md)**. The test machine was left at 0 / 0 spacing with all icons visible and Accessibility ungranted; the probe and mock builds were removed.

## Troubleshooting

Common problems and fixes are in [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md). Highlights:

- **Apps not appearing / permission card still visible** → on macOS 27.3 press **打开授权设置…** (opens the pane directly; it does not register a request), click **+** in **系统与 App 保护覆盖 / System & App Protection Override**, choose **菜单栏工坊** under Recently Requested or **选择 App… → 应用程序 → 菜单栏工坊**, then choose **覆盖系统保护 / Override System Protections** — not **选择 Apps** — confirm the five warnings, allow the override and enter your Mac password. Press **重新检查** for a fresh, visible result. If an app is missing or refuses Accessibility, add it with **添加其他应用…**.
- **Want another language?** Use the globe + `语言设置` segmented control at the top right of every page. It switches immediately and saves `appLanguage`; there is no language entry in the sidebar, no language page and no language menu item.
- **Chinese System Settings labels in an English / Japanese / Korean / Russian permission card** → fixed in 1.2.2: the non-Chinese cards are fully localised and use the real macOS 27.3 names. If a Chinese label or note still appears in a non-Chinese card on 1.2.2, report the interface language and a screenshot.
- **Permission-card buttons on the Icon Spacing page do nothing** → fixed in 1.2.1. The decorative preview below the card was swallowing real mouse clicks (the Hide page was unaffected; `AXPress` worked). On 1.2.1 a real click shows the feedback and opens the pane. If it still fails, click the window once to activate it and try again, and report app version, macOS build and whether the Hide page buttons work.
- **`隐藏暂未生效 · N 项待处理`** → read the reason under the banner. Usually an app is running from outside `/Applications`; move it to `/Applications` and reopen, quit it, or mark it hidden. The app retries automatically once the state changes.
- **`≪` appears** → lower the spacing or hide a few icons.
- **Spacing seems to do nothing** → system icons do not change; Weather and the input menu are not restarted; check that the apps are not excluded, that auto-apply is on (or click **立即应用**), and that they run from `/Applications` in fallback mode.
- **"Cannot verify the developer"** → right-click the app → Open, or clear the quarantine attribute (see [Installation](#installation)).
- **Need to start over or uninstall** → quit the app, then delete settings and the two host preferences; commands are in [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#restore-defaults-and-uninstall).

## Building from source

**Prerequisites:** macOS 27, Apple Silicon, and the Xcode Command Line Tools (`xcode-select --install`). The build uses `xcrun clang`, `swiftc`, `codesign` and `PlistBuddy`; no Xcode project file and no package manager are involved. It was tested with Swift 6.4.4 and Apple clang 21.

```bash
# From the repository root
./Scripts/build.sh        # compile shim + Swift sources, assemble and ad-hoc sign the app
./Scripts/install.sh      # build, quit a running copy, copy to /Applications, launch it
```

- `Scripts/build.sh` compiles `Sources/Services/VisibilityShim.m` with `clang -fobjc-arc -O2`, compiles all `Sources/**/*.swift` with `swiftc -swift-version 5 -O -target arm64-apple-macos27.0`, assembles `dist/MenuBar Studio.app` from `Resources/Info.plist`, `Resources/Icon/` and `Resources/Localization/` (copied to `Contents/Resources/Localization`), and signs it ad-hoc (`codesign --sign -`). It does not notarize.
- Outputs: `dist/MenuBar Studio.app` (and a local zip/install note if you create them). Both `dist/` and `.build/` are git-ignored; **do not commit build products** — binaries belong in GitHub Releases.
- The bundle identifier is `com.zta.MenuBarStudio`, the product name is `MenuBar Studio`, the display name is `菜单栏工坊`.

**Regenerating the app icon.** The icon is drawn programmatically (SDF shapes and gradients) by `tools/generate_icon.py`; see [tools/README.md](tools/README.md). It needs Python 3.9+, `numpy` (≥ 1.24), `Pillow` (≥ 10), and macOS's `iconutil` for the `.icns`:

```bash
python3 tools/generate_icon.py --proof   # writes Resources/Icon/* and tools/icon-proof.png
./Scripts/build.sh                      # rebuild so the bundle picks up the new icon
```

The script is deterministic and does not download anything. `--only-master`, `--skip-icns` and `--out` are also available.

**Checking translations.** The UI strings live in `Resources/Localization/{zh-Hans,en,ja,ko,ru}.json` (210 keys each, keyed by the original Simplified Chinese UI string). After editing a UI string or a translation, run:

```bash
python3 Scripts/check_localization.py   # parity/placeholder checks; en/ko/ru zero Han & CJK punctuation; ja no Chinese labels
```

It uses only the Python 3 standard library and exits non-zero on a mismatch. The checker enforces the 1.2.2 policy: every en/ko/ru translation value must contain no Han characters or CJK punctuation, and Japanese values must not contain Chinese system labels or notes. (Keys remain the Chinese source strings.) See [CONTRIBUTING.md](CONTRIBUTING.md#translations-and-localization) for the translation rules.

## Project layout

```
MenuBarStudio/
├── Sources/
│   ├── main.swift / AppDelegate.swift     # entry point, FirstClickWindow, menu bar icon, app menu
│   ├── Localization/
│   │   └── Localization.swift             # AppLanguage, L10n JSON loader/fallback, t/f, String.localized
│   ├── Models/
│   │   ├── AppModel.swift                 # @MainActor state: language, spacing, hiding, inventory, persistence
│   │   └── SystemItem.swift               # 9 system item IDs + 4 system component groups
│   ├── Services/
│   │   ├── AccessibilityPermission.swift  # AX trust check + permission pane URL (no prompt API)
│   │   ├── HostPreferences.swift          # CFPreferences access to the two host spacing keys
│   │   ├── MenuBarAppDetector.swift       # candidates from the inventory; fallback heuristic
│   │   ├── MenuBarInventory.swift         # parallel AXExtrasMenuBar scan + safety metadata
│   │   ├── SpacingService.swift           # write preferences, restart participating apps
│   │   ├── VisibilityService.swift        # assertion lifecycle
│   │   ├── VisibilityShim.h/.m            # Objective-C bridge to MenuBarClientCore
│   │   └── Shell.swift                    # small /usr/bin/open helper
│   └── Views/
│       ├── RootView.swift / Theme.swift / Components.swift
│       ├── SpacingPage.swift              # sliders, live preview, participants, apply status
│       ├── HidePage.swift                 # system items, extras, apps, picker sheet
│       ├── AccessibilityCard.swift        # first-run permission card
│       ├── LanguageSwitcher.swift         # top-right five-language segmented control
│       └── AboutPage.swift                # version, how-it-works, live status
├── Resources/
│   ├── Info.plist                         # macOS 27.0 minimum, bundle ID, AX usage string
│   ├── Icon/                              # AppIcon.icns, 1024/512 PNGs, iconset
│   └── Localization/                      # zh-Hans/en/ja/ko/ru.json (210 keys each)
├── Scripts/build.sh / install.sh / check_localization.py  # build, local install, translation check; dist/ is git-ignored
├── tools/generate_icon.py, README.md      # programmatic icon generator and its notes
├── docs/
│   ├── ARCHITECTURE.md                    # design, inventory pipeline, blockers, persistence
│   ├── TESTING.md                         # evidence, manual checklist, limitations, cleanup
│   ├── TROUBLESHOOTING.md                 # fixes, restore defaults, uninstall
│   └── screenshots/                       # captures referenced by the READMEs
├── .github/                               # issue forms and pull request template
├── CHANGELOG.md · CONTRIBUTING.md · SECURITY.md · LICENSE
├── README.md · README.zh-CN.md
```

## Contributing

Contributions are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) for development setup, code conventions, the manual testing checklist and what to include in a bug report. In short:

- Use the issue templates for bugs and feature requests; report security issues privately as described in [SECURITY.md](SECURITY.md).
- Keep the app dependency-free, network-free and local-only. Changes that touch hiding, Accessibility inventory or app relaunching need manual testing in both granted and fallback modes; there is no CI to do it for you. UI-string and translation changes must keep all five tables in `Resources/Localization/` in sync and pass `python3 Scripts/check_localization.py` (no Chinese labels or notes in non-Chinese tables); the top-right switcher is the only language setting.
- Update [CHANGELOG.md](CHANGELOG.md) and any affected docs. Do not commit `dist/`, `.build/` or zip artifacts.
- By contributing, you agree that your contributions are licensed under the MIT License. Be respectful and constructive in all project spaces.

## License

[MIT](LICENSE) © 2026 MenuBar Studio contributors.

MenuBar Studio is an independent project and is not affiliated with Apple. macOS is a trademark of Apple Inc. Other app names mentioned in the documentation (for example Stats, State, Clash Verge, iStat Menus, Ice, Thaw, Mos and Little Snitch) are used only to identify third-party software and remain trademarks of their respective owners.
