# Changelog

All notable changes to MenuBar Studio are documented in this file.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project uses [Semantic Versioning](https://semver.org/spec/v2.0.0.html). Versions are the app's `CFBundleShortVersionString`; `CFBundleVersion` is the build number.

## [Unreleased]

<!-- Record changes for the next release here. -->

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
