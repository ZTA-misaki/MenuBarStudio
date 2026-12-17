# Architecture

MenuBar Studio 1.4.1 is a single, non-sandboxed macOS app built directly with `swiftc`/`clang` from `Sources/` (no Xcode project) and linking only system frameworks. It does two jobs: adjust the spacing of third-party menu bar items, and hide selected menu bar items. Design rules: discover from the live Accessibility inventory instead of hard-coding apps; never over-hide; release what you take; no network or third-party code; report failures and blockers honestly.

## Components and data flow

| Piece | File | Role |
| --- | --- | --- |
| `AppModel` | `Sources/Models/AppModel.swift` | `@MainActor` source of truth: language, spacing, hidden sets, inventory, candidates, blockers, persistence |
| `AppLanguage` / `L10n` | `Sources/Localization/Localization.swift` | Five languages, JSON tables, fallback, `t`/`f`, `String.localized` |
| `MenuBarInventory` | `Sources/Services/MenuBarInventory.swift` | Parallel `AXExtrasMenuBar` scan; owner / unreadable / unnameable classification |
| `MenuBarAppDetector` | `Sources/Services/MenuBarAppDetector.swift` | Candidate list from inventory or fallback heuristic; picker list |
| `SpacingService` / `HostPreferences` | `Sources/Services/SpacingService.swift`, `HostPreferences.swift` | Read/write the host `NSStatusItemSpacing` preference; relaunch participating apps; clean up the legacy `NSStatusItemSelectionPadding` value on launch |
| `VisibilityService` / `VisibilityShim` | `Sources/Services/VisibilityService.swift`, `VisibilityShim.h/.m` | Assertion lifecycle; Objective-C runtime bridge to `MenuBarClientCore` (macOS 27+ only) |
| `LegacyDividerHider` | `Sources/Services/LegacyDividerHider.swift` | Experimental macOS 14–26 hide: bounded expanded `NSStatusItem` separator; removable, no private APIs |
| `SystemCompatibility` | `Sources/Models/SystemCompatibility.swift` | Pure OS profile: permission flow (14–26 Accessibility / 27.0–27.2 Device Control and Data Access / 27.3+ System & App Protection Override), hiding-backend policy, QA override parsing |
| `AccessibilityPermission` | `Sources/Services/AccessibilityPermission.swift` | `AXIsProcessTrusted()`, the Settings-pane URL, and the version-selected prompt + pane open |
| Views | `Sources/Views/*.swift` | `RootView` (pinned header + single scrolling dashboard), `SpacingSection`, `HideSection`, `AboutSection`, `AccessibilityCard`, `LanguageSwitcher`, shared components |
| `AppDelegate` | `Sources/AppDelegate.swift` | `FirstClickWindow`, window, status item, menus, AppKit language refresh |
| Localization tables | `Resources/Localization/*.json` | `zh-Hans`, `en`, `ja`, `ko`, `ru` — 256 keys each, keyed by the source Chinese string (some retired-page keys remain unused) |

Flow: launch/terminate events → `MenuBarInventory.scan()` → snapshot → `MenuBarAppDetector` candidates → spacing participants / `visibilityBlockers()` → `SpacingService` / `VisibilityService`. Services are stateless or own only their assertion handle.

## Process, threading and timeouts

- `main.swift` enters `NSApplication`; `AppDelegate` creates the window (`NSHostingView<RootView>`), status item and menus. Closing the window does not quit; the app stays in the menu bar and Dock.
- `AppModel.start()` loads `UserDefaults`, heals out-of-range host spacing values, reads trust, starts a 1.5 s trust timer, observes launch/terminate and `didBecomeActive`, and re-applies saved hiding 650 ms after launch if needed.
- UI state and mutations run on the main actor. The inventory scan runs on a global queue with one `concurrentPerform` iteration per app: 0.15 s AX timeout, one retry at 0.5 s.
- Spacing restarts run in a task group: SIGTERM up to 2.0 s, SIGKILL up to 1.2 s, 180 ms release pause, 300 ms respawn grace in `/Applications` (1.4 s outside), `open -g -a` (12 s timeout, then `open -g -b`), up to 10 s for a new PID, 700 ms settle.
- `AppModel.shutdown()` cancels tasks, removes observers, persists settings and releases the hiding assertion.

## Inventory

- **Trusted:** `MenuBarInventory` reads each running app's public `AXExtrasMenuBar`, counts items per app, and records unreadable apps and items whose process has no bundle ID (unnameable).
- **Classify:** owners inside `/Applications` are safe; `/System`, `/usr`, `/Library/Apple` are system locations; anything else counts as outside Applications.
- **Fallback:** without trust, candidates come from `knownMenuBarBundles`/`knownItemCounts` caches plus a heuristic (`LSUIElement`/accessory apps in `/Applications` or `~/Applications`). The list is a guess and may be incomplete.
- **Caches:** known bundles and item counts persist to `UserDefaults`; pinned apps added with **添加其他应用…** are never pruned. Scans are triggered by launch/terminate, trust changes, control actions (including opening the add-app picker) and spacing applies.

## Spacing

- **Preferences:** host-global `NSStatusItemSpacing` via `CFPreferences` (`kCFPreferencesAnyApplication`, current user, current host). Range 0–16 pt; out-of-range values are healed at launch. The slider starts at 0 because negative values are clamped to 0 for variable-length status items — what real apps use (fixed-width image items do respond; tested). `恢复初始值` returns to the first-run baseline. **Removed:** the ineffective 0–16 pt `NSStatusItemSelectionPadding` (“选中边距 / Selection Padding”) control from 1.4.0 and earlier; a leftover `NSStatusItemSelectionPadding` host value and `initialPadding` default are deleted at launch so macOS’s own default applies again. The app no longer writes that key.
- **Apply:** debounce 430 ms while dragging with auto-apply on; releasing calls `endSliderEditing()` and applies immediately. An apply writes the `NSStatusItemSpacing` preference, then restarts eligible third-party owners (running candidates ∩ known owners ∪ hidden apps, minus excluded chips) once per bundle, in parallel. Failure counts are reported; the preference stays written.
- **Never restarted:** Apple system items and system-managed agents (Weather, input menu). The app does not restart a bundle once per icon.
- **No preview widget (since 1.4.1):** the real menu bar updates live, so `MenuBarPreview` / `PreviewSample` and the `6 + spacing*0.95` mock gap were removed. There is no mock strip, sample icon row, or “拖动即预览” badge anymore. (Historical: the old preview was `.allowsHitTesting(false)` because its overflow swallowed permission-card clicks — see 1.2.1 in CHANGELOG; that component and the scroll-performance issue it caused are gone.)

## Hiding

- **Backend selection (1.4.0, every launch):** `AppModel.hidingBackend` = native if `compatibility.supportsHiding` and the runtime `MBSVisibilityIsAvailable()` probe succeed; else `dividerFallback` if `compatibility.allowsLegacyDividerFallback` (macOS 14–26, or a future major where the native framework is missing); else `unavailable`. Native visibility is never treated as present on macOS 14–26.
- **Native mechanism (macOS 27):** `MenuBarClientCore.framework` (the assessment-mode menu bar restriction): `MBAssessmentModeConfiguration` with allowed system item IDs + bundle IDs, and `MBAssessmentModeAssertion` to activate/invalidate. `VisibilityShim.m` `dlopen`s the framework and resolves classes/selectors at runtime; if anything is missing, hiding reports an error and the UI selects the fallback/explanation.
- **Legacy separator mechanism (macOS 14–26, experimental):** `LegacyDividerHider` creates its own `NSStatusItem` (`arrow.left.and.right`, autosave name `com.zta.MenuBarStudio.legacyHideDivider`). Expanding its `length` to `max(500, min(screenWidth + 200, 4000))` pushes every status item to its left off-screen (Dozer/Hidden Bar technique). Collapsing it to `squareLength` lets the user ⌘-drag the boundary; quitting removes the item. Bounded to avoid the memory blow-up seen with ~10,000 pt on macOS 26. No private APIs and no Accessibility grant. It is section-based, not per-item; on macOS 27 it is not offered because expanded-length hiding no longer works there.
- **Allow-list, not deny-list:** system IDs are `0..<64` minus `hiddenSystemIDs` (9 selectable: 0 battery, 1 Bluetooth, 2 clock, 3 display, 4 keyboard, 5 sound, 6 Wi‑Fi, 7 screen mirroring, 8 Control Center). Bundle IDs are the union of running apps, the app itself, pinned apps, candidates and the four system-extra bundles (`weather.menu`, `TextInputMenuAgent`, `controlcenter`, `systemuiserver`), minus `hiddenSystemBundles ∪ hiddenAppBundles`; the app's own bundle is always allowed.
- **Blockers (hide pauses, all icons stay visible):** own app outside `/Applications`; unnameable items; visible apps outside Applications; unreadable outside apps. Any blocker invalidates the current assertion and shows localised reasons; hiding retries when state changes. Blockers are not polled on a timer.
- **Re-evaluation:** hide toggles (140 ms debounce), language switch while hiding, **全部显示**, launch/terminate, permission changes, and re-apply 650 ms after launch.
- **Lifecycle:** the assertion is held only by the running process. Quitting, crashing, or **全部显示** releases it and restores every icon. Hiding is per app/bundle or per built-in system item — not per icon. While active, Notification Center clicks and microphone/camera indicators may be affected, and hiding the clock removes the time.

## Accessibility permission and click delivery

macOS 27.3 no longer shows the `AXIsProcessTrustedWithOptions(prompt: true)` alert and does not add the app to the permission list by itself. The user adds MenuBar Studio under **System Settings → Privacy & Security → System & App Protection Override** and chooses **Override System Protections** (not **Choose Apps**); the app notices the grant within ~1–2 s.

- **Routing (1.4.0):** `AccessibilityPermission.beginGrantFlow(for: compatibility.permissionFlow)`:
  - macOS 14–26 → calls `AXIsProcessTrustedWithOptions(prompt: true)` (registers the app / shows the system alert), then opens `x-apple.systempreferences:…Privacy_Accessibility` (Accessibility).
  - macOS 27.0–27.2 → same prompt call, same anchor; macOS resolves it to **Device Control and Data Access**.
  - macOS 27.3+ → **does not call the prompt** (suppressed, ~8–10 s block and wrong pane); only opens the anchor, which resolves to **System & App Protection Override**. The user adds the app and chooses Override System Protections.
- The card is a compact banner in the single-page dashboard. Its header row shows the purpose, the `PermissionFlow`-selected flow hint, **打开授权设置…**, **重新检查** and **查看/收起授权步骤**; the 3 steps and auto-match line live in the collapsible step box, and `为什么需要辅助功能？` stays a separate disclosure. A fallback hint tells the user where to look under Privacy & Security if a future macOS renames the pane. **重新检查** expands the steps so its “请按上方步骤操作” feedback always points at visible steps.
- **Card feedback/state:** feedback text stays `已打开设置页，请按上方步骤操作。` / `尚未检测到授权（%1$@ 检查）· 请按上方步骤操作。`; state is `AccessibilityFeedback` (`.none`, `.settingsOpened`, `.scanning`, `.grantedCheck(Date)`, `.notTrusted(Date)`, `.revoked`), rendered from the current language. The card is hidden once trust is granted; the compact About card then shows `辅助功能 → 已授权`.
- `handleAppBecameActive()` refreshes trust; a `.settingsOpened` note less than 1.2 s old is kept (so the same click's activation does not overwrite it), while a later return shows a fresh `.notTrusted`.
- **Click delivery (retained):** `FirstClickWindow` (`NSWindow` subclass in `AppDelegate`) activates the app and makes the window key before dispatching an inactive `leftMouseDown`. Real mouse clicks were re-verified on the single-page build: the slider drag, battery hide/reveal, language switch, permission steps toggle, re-check, add-app overlay close and GitHub link all respond on the first click. The old `MenuBarPreview` hit-testing workaround is no longer needed; the preview is gone.
- **Label sources:** macOS 27.3 labels come from the installed `SecurityPrivacyExtension.appex/Contents/Resources/Localizable.loctable`, cross-checked with Apple's localized support article for each language ([en-us](https://support.apple.com/en-us/149699), [ja-jp](https://support.apple.com/ja-jp/149699), [ko-kr](https://support.apple.com/ko-kr/149699), [ru-ru](https://support.apple.com/ru-ru/149699)) and an [English MacWhisper walkthrough](https://docs.macwhisper.com/article/62-dictation-on-macos-273-allowing-macwhisper-in-system-app-protection-override).

## Localization

- **Five tables, 256 keys each** in `Resources/Localization/`: `zh-Hans` is the source; `en`, `ja`, `ko`, `ru` are fully target-language — **no Chinese labels, notes or parentheses** (since 1.2.2). Keys remain the original Chinese UI strings; some old unused keys remain (preview and retired-page strings were removed in the single-page refresh).
- **Runtime:** `L10n.t` resolves current language → `zh-Hans` → key; `L10n.f` formats positional specifiers. Dynamic state (`SpacingApplyNote`, `SpacingPhase.failed(Int)`, `AccessibilityFeedback`, blockers) stores structure, not strings, so feedback re-renders after a switch.
- **Switcher:** the `LanguageSwitcher` (globe + localised label + five native names) is the only language setting; pinned at the right of the single-page header. There is no sidebar, separate page or menu item. `appLanguage` persists; `AppDelegate` refreshes menus, window title and tooltip on `.appLanguageDidChange`; dashboard content is rebuilt via `.id(model.language)`.
- **Rules enforced by `Scripts/check_localization.py`:** key parity with `zh-Hans`, placeholder parity, non-empty values, no stray `%`; every `en`/`ko`/`ru` value has **zero Han characters and zero CJK punctuation**; `ja` values must not contain listed Chinese labels/notes (kanji, kana and Japanese punctuation allowed). The checker verifies consistency, not translation quality.
- **Limits:** translations are not native-speaker reviewed; not every page × language was inspected; macOS system dialogs remain in the system language.

## Scroll performance

- **Historical (1.2.2, before the single-page refresh):** the Icon Spacing page scrolled at ~39 fps (393 frames / 10 s, mean 25.47 ms, p95 48.22 ms, max 61.78 ms, 255 frames >20 ms, 132 >33 ms); Hide Icons ran at ~120 fps (1200 frames, mean 8.33 ms, 0 drops).
- **Root cause:** the pulsing `StatusDot` in the preview footer used `withAnimation(.easeOut(duration: 1.9).repeatForever(autoreverses: false))` **inside the ScrollView content**. It invalidated scroll-content layers every frame; `sample` showed main-thread software rasterisation (`CABackingStoreUpdate_` → `ripc_DrawShading` → `rgba64_image_mark` / `rgba64_shade_axial_RGB`) through the preview's `.blur(85–95)` glows and shadows.
- **Fix (1.2.2):** the preview footer used a static green dot; the sidebar `StatusDot` pulse (outside the ScrollView) remained. **Since 1.4.1:** the preview, sidebar and `StatusDot` are removed; the dashboard header status is a static `PillLabel` outside the ScrollView, and no continuous animation exists in scroll content.
- **Result (release build):** 1199 frames / 10 s, mean 8.34 ms, p95 8.83 ms, max 16.65 ms, 0 frames >20/33 ms; Hide Icons: 1200 frames, mean 8.33 ms, p95 9.11 ms, max 11.87 ms, 0 drops.
- **Rule:** do not put `repeatForever` or other continuous animations inside scroll content. (The single-page dashboard keeps all pulsing/indeterminate indicators outside scroll content or scoped to a single applying state.) Measure scroll with a temporary `CADisplayLink`/auto-scroll probe and remove the probe before release; the 1.3.0 `ScrollProbe.swift` and its `AppDelegate` hook are not in the shipped source.

## Build and run

```bash
./Scripts/build.sh     # → dist/MenuBar Studio.app (ad-hoc signed)
./Scripts/install.sh   # build, quit any running copy, install to /Applications, launch
./Scripts/package_dmg.sh  # → dist/MenuBar Studio <version>.dmg (UDZO, HFS+)
python3 Scripts/check_localization.py
```

- Prerequisites: macOS 27, Apple Silicon, Xcode Command Line Tools (tested with Swift 6.4.4 / Apple clang 21). No Xcode project, no packages.
- `build.sh` compiles `VisibilityShim.m` with `clang -mmacosx-version-min=14.0`, all `Sources/**/*.swift` with `swiftc -swift-version 5 -O -target arm64-apple-macos14.0`, copies `Resources/Info.plist`, the icon and `Resources/Localization/` into the bundle, then signs ad-hoc (`codesign --sign -`).
- Bundle ID `com.zta.MenuBarStudio`; product name `MenuBar Studio`; display name `菜单栏工坊`. Build products (`dist/`, `.build/`) are git-ignored; binaries belong in Releases.
- **Release artifacts:** `MenuBar Studio <version>.dmg` is primary (volume: `MenuBar Studio.app`, an `Applications` symlink and `安装说明.txt`; `package_dmg.sh` builds it from `dist/MenuBar Studio.app` with `hdiutil`, UDZO, HFS+). A zip is the alternative; `SHA256SUMS.txt` lists hashes. 1.3.1 is packaging-only — app code is unchanged from 1.3.0.
- The app icon is generated by `tools/generate_icon.py` (needs Python 3.9+, numpy, Pillow, `iconutil`); see `tools/README.md`.

## File map

```
Sources/
├── main.swift, AppDelegate.swift    entry, FirstClickWindow, window, status item, menus, AppKit language refresh
├── Localization/Localization.swift  AppLanguage, L10n, t/f, String.localized, language notification
├── Models/AppModel.swift            state, actions, inventory refresh, blockers, persistence
├── Models/SystemItem.swift          9 system items, 4 system-extra bundles
├── Services/                        AccessibilityPermission, HostPreferences, MenuBarInventory,
│                                    MenuBarAppDetector, SpacingService, VisibilityService,
│                                    LegacyDividerHider, VisibilityShim.h/.m, Shell
└── Views/                           RootView, LanguageSwitcher, SpacingSection, HideSection,
                                     AboutSection, AccessibilityCard, Components, Theme
Resources/                           Info.plist, Icon/, Localization/*.json (256 keys each)
Scripts/                             build.sh, install.sh, package_dmg.sh, check_localization.py, check_compatibility.swift
docs/                                ARCHITECTURE.md, TESTING.md, TROUBLESHOOTING.md, VERSIONS.md, screenshots/; index.html + assets/ (GitHub Pages)
```

## Known limits

- **Live Accessibility inventory is unverified:** the permission stayed ungranted on the build machine; the grant/revoke path and `AXExtrasMenuBar` scan against real apps were not run (aggregation/safety logic was tested with a simulated snapshot). Permission UI, prompt-API removal, real-mouse clicks and localisation were verified live in fallback mode.
- **macOS 14–26 are not yet real-device tested:** 1.4.0/1.4.1 builds for 14.0 and their routing, UI and divider item creation were verified on 27.3 with `--os-override` / `qaOSOverride`; the real legacy prompt, spacing effect and divider hide still need a device pass.
- **Inactive-window first click** (`FirstClickWindow`) is code-reviewed only; real clicks were tested on an active/key window.
- **One machine, one OS build, Apple Silicon only**; apply times (~1.1–1.5 s), the `≪` threshold and scroll numbers are observations, not guarantees. The scroll probe was temporary and removed.
- **Private API:** `MenuBarClientCore` and the `MBSystemItemIdentifier` numeric IDs may change in a future macOS; hiding then reports an error instead of crashing.
- **Blockers are not polled:** moving an app into `/Applications` without a state change may need a relaunch to be noticed.
- **Not notarized, ad-hoc signed:** replacing/rebuilding the app may require granting Accessibility again. Some old screenshots (`hide.jpg`, `menubar-*.png`) are earlier captures.
