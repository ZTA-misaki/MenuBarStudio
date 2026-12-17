# MenuBar Studio · 菜单栏工坊

[English](README.md) · [简体中文](README.zh-CN.md)

**Website:** [zta-misaki.github.io/MenuBarStudio](https://zta-misaki.github.io/MenuBarStudio/) · **GitHub:** [ZTA-misaki/MenuBarStudio](https://github.com/ZTA-misaki/MenuBarStudio)

**A lightweight, local-first macOS menu bar manager: tune icon spacing in real time and hide menu bar items (native per-item hiding on macOS 27; experimental separator hide on older systems) — all on one page.**

![MenuBar Studio — single-page dashboard](docs/screenshots/dashboard.jpg)

MenuBar Studio (菜单栏工坊) is a small SwiftUI + AppKit utility for **macOS 14 and later on Apple Silicon**. It detects the running macOS version at every launch and selects the best permission flow and hiding implementation available there.

## Highlights

- **Version-aware permissions.**
  The permission card follows the running macOS: macOS 14–26 → Privacy & Security → **Accessibility** (system prompt works); macOS 27.0–27.2 → **Device Control and Data Access** (prompt works); macOS 27.3+ → **System & App Protection Override** (manual add, no prompt). A fallback hint covers pane renames after future macOS updates.
- **All controls on one page.**
  A single dashboard brings icon spacing, icon hiding, permissions and a compact about/status card together. No sidebar, no page switching; the language switcher and quit action stay pinned in the header. The permission steps and privacy explanation expand in place only when needed.
- **Icon spacing, live in the menu bar.**
  One 0–16 pt slider adjusts third-party menu bar icon spacing; the real menu bar is the preview, so there is no mock preview widget. macOS 14–26 use the same `NSStatusItemSpacing` host preference; built-in icons there may only update after logging in again. (The ineffective Selection Padding slider from 1.4.0 has been removed; its leftover preference is cleaned up at launch.)
- **Hide icons — natively on 27, experimentally on older systems.**
  On macOS 27, hide 9 built-in items, 4 groups of extras, or every icon of an app; quitting or **Restore All Icons** restores everything. On macOS 14–26, **Separator hiding (experimental)** expands a ↔ divider to push every icon left of it off-screen — section-based, not per-item, and removed on quit.
- **Five languages.**
  简体中文, English, 日本語, 한국어, Русский — switch from the top-right control; the choice is saved. Permission cards use the real pane names of the current macOS mode in each language.
- **Local-only and read-only.**
  No network, telemetry or analytics. Accessibility is used read-only for `AXExtrasMenuBar`; no Screen Recording, Input Monitoring or Full Disk Access. The legacy separator hide needs no Accessibility permission.
- **Small and smooth.**
  Native SwiftUI/AppKit, no third-party dependencies. Spacing, hiding, permissions and about/status are sections of one smooth scrolling dashboard.

## Requirements

- **macOS 14 Sonoma or later** on **Apple Silicon** — built with target `arm64-apple-macos14.0`, tested on macOS 27.3. Intel, Windows and Linux are not supported.
- **Accessibility** for automatic discovery; without it the app uses a limited fallback mode. The legacy separator hide needs no Accessibility grant.
- **Xcode Command Line Tools** to build from source.

## Install

**From a release.** Download the latest **DMG** (v1.4.1) from this repository's **Releases** page, open it and drag `MenuBar Studio.app` into `/Applications`. A **zip** is also attached as an alternative; `SHA256SUMS.txt` lists checksums. Releases are ad-hoc signed and **not notarized**: on first launch, right-click the app → **Open** (or run `xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"`). On macOS 27, run the app from `/Applications` so the visibility restriction can keep its own icon visible.

**From source.**

```bash
./Scripts/build.sh     # → dist/MenuBar Studio.app (deployment target macOS 14.0)
./Scripts/install.sh   # build, install to /Applications, launch
```

## First run

MenuBar Studio detects the running macOS version at launch and shows the matching guide on the compact permission card; click **Show permission steps** to expand the three steps (the card states the detected version):

| Your macOS | Permission pane | Grant flow |
| --- | --- | --- |
| **14–26** | Privacy & Security → **Accessibility** | Click **Open Permission Settings…**; accept the system prompt; turn on MenuBar Studio (or **+** → add it from Applications). |
| **27.0–27.2** | Privacy & Security → **Device Control and Data Access** | Click **Open Permission Settings…**; accept the prompt; turn on MenuBar Studio (or **+** → Applications). |
| **27.3+** | Privacy & Security → **System & App Protection Override** | Click **Open Permission Settings…** → **+** → MenuBar Studio → **Override System Protections** (not **Choose Apps**) → confirm the warnings, enter your password, **Modify Settings**. |

Return to the window: trust is detected in about 1–2 s. If it still isn't active, quit and reopen the app. On macOS 27.3+ the old prompt is suppressed; on 27.2 and earlier the app calls it before opening the pane. Without the grant the app runs in a limited **fallback mode** (spacing works; inventory is estimated). Walkthrough and traps: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Languages

The interface is available in Simplified Chinese, English, Japanese, Korean and Russian. Switch any time from the globe control in the top bar; the choice is saved. Permission labels use the real pane names for the current macOS mode in each language.

*The `languages.png` / `permission-card-languages.png` images in the screenshot folder were captured on the earlier multi-page layout (1.4.0) and have not been re-shot for the single-page dashboard yet.*

## Good to know

- **Older macOS is not yet real-device tested.** 1.4.0/1.4.1 build for macOS 14.0 and their three permission routes, capability fallback, legacy UI and divider toggle were verified on 27.3 using the `--os-override` QA switch; the legacy system prompt, spacing and divider hide still need validation on actual macOS 14–26 Macs.
- **Experimental separator hide (macOS 14–26).** In the **Hide Icons** section → **Separator hiding (experimental)**. Turn the switch on to push everything left of the ↔ separator off-screen. To move the boundary, turn the switch off, hold **⌘** and drag the separator, then turn it on again. Quitting removes the separator and restores all icons. It cannot hide individual items; system icons left of the divider are hidden too.
- **Future macOS updates.** The native visibility framework is re-probed on every launch and the app never assumes it is present: if it disappears after an OS update, the app falls back to the separator method (on non-27 systems) or shows an explanation, without a reinstall. A future macOS that changes its private APIs or pane names may still need an app update; the permission card includes a fallback hint for renamed panes.
- **`≪` overflow.** With many icons, large spacing can fold items behind `≪`; lower the spacing (or hide a few icons on macOS 27).
- **Not native-reviewed.** Translations are checked for consistency and no-Chinese-label rules, not by native speakers.

## What's new in 1.4.1

- **Single-page dashboard redesign.** Sidebar and page switching are gone; icon spacing, hiding (system items, extras, apps and add-app), permissions, language and a compact about/status card all live on one page. The permission card is a compact banner with collapsible steps, the About content is condensed into a status card, and hide tiles were tightened so labels stay readable at the minimum window width.
- **Live-preview widget removed.** `MenuBarPreview` (the mock menu bar strip, sample icons and `6 + spacing * 0.95` gap) is gone: the real menu bar updates live, so the mock was redundant. Preview labels, the “拖动即预览 / live preview” badge and preview-only localisation keys were removed (now 256 keys × 5 tables).
- **Selection Padding removed.** See [CHANGELOG.md](CHANGELOG.md#141---2026-12-17); old `NSStatusItemSelectionPadding` / `initialPadding` values are cleaned up at launch.
- **New screenshots.** `dashboard.jpg`, `dashboard-hidden.jpg`, `dashboard-lower.jpg`, `permission-steps.jpg`; the earlier separate pages remain only as historical captures.

## What's new in 1.4.0

- **macOS 14+ compatibility & automatic routing.** Deployment target lowered to macOS 14.0; `SystemCompatibility` selects Accessibility (14–26), Device Control and Data Access (27.0–27.2) or System & App Protection Override (27.3+) guidance; hiding selects native visibility, experimental separator fallback, or unavailable based on a runtime probe; no reinstall for OS updates.
- **Legacy hiding (experimental).** Expanded separator `NSStatusItem` with a bounded width (≤ 4000 pt) on macOS 14–26; no private APIs, no Accessibility grant; restore on toggle off, **Restore All Icons**, or quit.
- **Compatibility UI & docs.** About compatibility banner, capability status, version-aware spacing/hiding notes, permission fallback hint, 259 localisation keys, 59 routing checks (`Scripts/check_compatibility.swift`), and refreshed Pages/version archive.

## Docs

- [Architecture](docs/ARCHITECTURE.md) — components, compatibility routing, spacing/hiding, permission flow
- [Testing](docs/TESTING.md) — verified behaviour, numbers, known gaps
- [Troubleshooting](docs/TROUBLESHOOTING.md) — permissions per macOS, hiding, spacing, install
- [Contributing](CONTRIBUTING.md) — build, localisation, PR rules
- [Security](SECURITY.md) — permissions, local data, reporting
- [Changelog](CHANGELOG.md) — release history
- [Version history](docs/VERSIONS.md) — archived v1.1.0–v1.4.1 builds with notes and links
- [All screenshots](docs/screenshots/)

## License

[MIT](LICENSE) © 2026 MenuBar Studio contributors. Not affiliated with Apple; macOS is a trademark of Apple Inc.
