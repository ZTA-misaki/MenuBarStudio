<div align="center">
  <a href="https://zta-misaki.github.io/MenuBarStudio/">
    <img src="docs/assets/readme-banner-en.jpg" alt="MenuBar Studio 1.4.1 — Your menu bar, in perfect order. One page. Real-time icon spacing. Native icon hiding. Five languages." width="100%">
  </a>
</div>

<p align="center">
  <a href="https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.2/MenuBar-Studio-1.4.2.dmg"><img src="https://img.shields.io/badge/Download-DMG-6A58EF?style=for-the-badge&logo=apple&logoColor=white" alt="Download DMG"></a>
  <a href="https://zta-misaki.github.io/MenuBarStudio/"><img src="https://img.shields.io/badge/Website-Live-0F9C8C?style=for-the-badge&logo=googlechrome&logoColor=white" alt="Website"></a>
  <a href="https://github.com/ZTA-misaki/MenuBarStudio/releases/tag/v1.4.2"><img src="https://img.shields.io/badge/Release-1.4.1-B4770F?style=for-the-badge&logo=github&logoColor=white" alt="Release 1.4.1"></a>
</p>

<p align="center">
  <img alt="latest release" src="https://img.shields.io/github/v/release/ZTA-misaki/MenuBarStudio?style=flat-square&label=release&color=6a58ef">
  <img alt="MIT license" src="https://img.shields.io/badge/license-MIT-0f9c8c?style=flat-square">
  <img alt="macOS 14+" src="https://img.shields.io/badge/macOS-14%2B-2f3542?style=flat-square&logo=apple&logoColor=white">
  <img alt="Apple Silicon" src="https://img.shields.io/badge/Apple%20Silicon-arm64-2f3542?style=flat-square">
  <img alt="5 languages" src="https://img.shields.io/badge/languages-5-b4770f?style=flat-square">
  <a href="https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.2/MenuBar-Studio-1.4.2.dmg"><img alt="DMG size" src="https://img.shields.io/badge/DMG-2.9%20MB-6a58ef?style=flat-square"></a>
</p>

<p align="center"><sub><a href="README.md">English</a> · <a href="README.zh-CN.md">简体中文</a> · <a href="https://zta-misaki.github.io/MenuBarStudio/">Website</a> · <a href="https://github.com/ZTA-misaki/MenuBarStudio/releases/tag/v1.4.2">v1.4.1 release</a></sub></p>

# MenuBar Studio · 菜单栏工坊

**Tidy a crowded menu bar in under a minute: adjust icon spacing live, hide the icons you do not need, show everything again with one click.**

> **Compatibility at a glance** — Native per-item hiding needs **macOS 27**; on **macOS 14–26** hiding is an experimental separator that hides a whole section. Icon spacing works on macOS 14+. Apple Silicon only. The app is ad-hoc signed and not notarized, so first launch needs a manual Gatekeeper confirmation (see Install).

MenuBar Studio (菜单栏工坊) is a free, local-first macOS menu bar manager for **macOS 14 and later on Apple Silicon**. Drag one slider and the real menu bar adopts the new icon spacing; hide menu bar items natively on macOS 27 (or use an experimental separator hide on macOS 14–26); switch the whole app between five languages. No mock preview, no network, no telemetry, no account.

> **New in 1.4.1 — the one-page refresh.** The ineffective **Selection Padding** slider and the redundant **mock live preview** are gone: the real menu bar is the preview. Everything now lives on a single scrolling dashboard, with a compact permission card and about/status card. **[What changed ↓](#whats-new-in-141)** · **[Release notes](https://github.com/ZTA-misaki/MenuBarStudio/releases/tag/v1.4.2)**

**Jump to:** [Screenshots](#screenshots) · [Install](#install) · [Permissions by macOS](#permissions-by-macos) · [What's new](#whats-new-in-141) · [Verified & pending](#verified--pending) · [Docs](#docs)

## Highlights

- **One page, no page switching.** Icon spacing, hiding (system items, extension groups, apps), permissions, language and a compact about/status card live in one smoothly scrolling dashboard. The language switcher and Quit stay pinned in the header; permission steps expand in place only when needed.
- **The real menu bar is the preview.** A single **0–16 pt** slider changes third-party icon spacing; release to apply, or turn off auto-apply. No mock strip, no fake sample icons. Only apps that actually own icons are relaunched.
- **Hide icons — natively on 27, experimentally on older systems.** On macOS 27, hide **9 built-in items**, **4 extension groups** or every icon of an app; **Show All** or quitting restores everything. On macOS 14–26, **Separator hiding (experimental)** pushes every icon left of a ↔ divider off-screen — section-based, not per-item, and removed on quit.
- **Version-aware permissions.** At every launch the permission card follows the running macOS: **14–26 → Accessibility** · **27.0–27.2 → Device Control and Data Access** · **27.3+ → System & App Protection Override**. A fallback hint covers future pane renames.
- **Local-only and read-only.** No network, telemetry or analytics. Accessibility is used only for read-only `AXExtrasMenuBar` discovery — never window contents or keystrokes. No Screen Recording, Input Monitoring or Full Disk Access.
- **Small, native, open source (MIT).** SwiftUI + AppKit, no third-party dependencies, a ~2.9 MB DMG. Every line, build script and packaging script is in this repository.

## Screenshots

<p align="center">
  <a href="docs/screenshots/en/dashboard.jpg"><img src="docs/screenshots/en/highlight-hero.jpg" alt="MenuBar Studio 1.4.1 on macOS 27.3 — icon spacing at 12 pt applied to three apps, Battery hidden, Show All available" width="100%"></a>
</p>
<p align="center"><sub><b>1.4.1 on macOS 27.3</b> — spacing at 12 pt, applied to 3 apps; Battery hidden. <a href="docs/screenshots/en/dashboard.jpg">See the full window →</a></sub></p>

| Icon spacing · drag, live | Hide icons · one click, restore any time |
| :---: | :---: |
| <img src="docs/screenshots/en/highlight-spacing.jpg" alt="Icon spacing close-up: the slider at 12 pt, applied to 3 apps in 1.5 s"> | <img src="docs/screenshots/en/highlight-hide.jpg" alt="Hide icons close-up: Battery hidden, with the hidden count and Show All"> |
| <sub>0–16 pt · third-party icons only; 3 apps in 1.5 s</sub> | <sub>Battery hidden · header, section and about card stay in sync</sub> |

<p align="center"><img src="docs/screenshots/en/highlight-permission.jpg" alt="Permission guide close-up: the three manual macOS 27.3 steps, expanded in place" width="100%"></p>
<p align="center"><sub><b>Permission guide, matched to macOS 27.3</b> — three manual steps expand in place; Re-check reports a timestamped result.</sub></p>


## Install

**Requirements:** macOS 14 Sonoma or later · Apple Silicon (arm64) · ~2.9 MB. Full walkthrough and traps: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

### From a release (recommended)

1. Download **[MenuBar-Studio-1.4.1.dmg](https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.2/MenuBar-Studio-1.4.2.dmg)** from Releases.
2. Open the DMG and drag **MenuBar Studio** into **Applications**.
3. Launch it. If macOS says the developer can't be verified, right-click the app → **Open** — the build is ad-hoc signed and **not notarized** — or run:

   ```bash
   xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"
   ```

4. Follow the in-app permission card (see [Permissions by macOS](#permissions-by-macos)). On macOS 27, run the app from `/Applications` so hiding can't hide its own icon.
5. Prefer a ZIP? [MenuBar-Studio-1.4.1.zip](https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.2/MenuBar-Studio-1.4.2.zip) · [SHA256SUMS.txt](https://github.com/ZTA-misaki/MenuBarStudio/releases/download/v1.4.2/SHA256SUMS.txt) (`shasum -a 256 -c SHA256SUMS.txt`).

> Download only from this repository's Releases and verify the checksum. Releases are ad-hoc signed, not notarized.

### With Homebrew

```bash
brew install --cask ZTA-misaki/tap/menu-bar-studio
```

Installs the same release DMG from the project's own [Homebrew tap](https://github.com/ZTA-misaki/homebrew-tap). First launch still needs right-click → **Open** (ad-hoc signed, not notarized).

### From source

```bash
./Scripts/build.sh     # → dist/MenuBar Studio.app  (deployment target macOS 14.0)
./Scripts/install.sh   # build, install into /Applications, launch
```

Requires Xcode Command Line Tools (`xcode-select --install`). For a DMG: `./Scripts/package_dmg.sh` (see [Scripts](Scripts/)).

## Permissions by macOS

The app detects the running macOS at launch and shows the matching guide in the compact permission card; click **Show permission steps** to expand the three steps.

| Your macOS | Permission pane | Grant flow |
| --- | --- | --- |
| **14–26** | Privacy & Security → **Accessibility** | Click **Open Permission Settings…**; accept the system prompt; turn on MenuBar Studio (or **+** → add it from Applications). |
| **27.0–27.2** | Privacy & Security → **Device Control and Data Access** | Click **Open Permission Settings…**; accept the prompt; turn on MenuBar Studio (or **+** → Applications). |
| **27.3+** | Privacy & Security → **System & App Protection Override** | Click **Open Permission Settings…** → **+** → MenuBar Studio → **Override System Protections** (not **Choose Apps**) → confirm the warnings, enter your password, **Modify Settings**. |

Return to the window: trust is detected in about 1–2 s. If it still isn't active, quit and reopen the app. **Permission and password dialogs are handled by macOS — MenuBar Studio never sees or stores your password.** Without the grant the app runs in a limited **fallback mode** (spacing works; the inventory is estimated). Walkthrough and traps: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md), [SECURITY.md](SECURITY.md).

## What's new in 1.4.1

- **Single-page dashboard.** The sidebar and page switching are gone: spacing, hiding (system items, extras, apps and add-app), permissions, language and a compact about/status card live on one page. The permission card is a compact banner with collapsible steps and a separate "Why Accessibility?" disclosure.
- **Mock preview removed.** `MenuBarPreview` (the fake menu bar strip, sample icons and `6 + spacing * 0.95` formula) is gone; the real menu bar is live. Preview-only labels, the "drag to preview" badge and preview localisation keys were removed (now 256 keys × 5 tables).
- **Selection Padding removed.** The ineffective slider is gone; old `NSStatusItemSelectionPadding` / `initialPadding` values are cleaned up at launch. One 0–16 pt spacing slider remains.
- **Tighter cards and new captures.** Hide tiles were tightened, the About page became a compact status card, and the [screenshots](#screenshots) above were captured on 1.4.1.

**Before that:** 1.4.0 lowered the deployment target to macOS 14.0, added the three version-aware permission routes and introduced the experimental separator hide for macOS 14–26. Full details: [CHANGELOG.md](CHANGELOG.md) · [docs/VERSIONS.md](docs/VERSIONS.md).

## Verified & pending

Tested on one Apple Silicon Mac, **macOS 27.3**, in **fallback mode** (Accessibility was never granted). Details and exact gaps: [docs/TESTING.md](docs/TESTING.md).

| Area | Status |
| --- | --- |
| macOS 27.3 single-page UI — spacing, hide/reveal, permission steps, add-app, English↔Chinese switch | **Verified live** on 27.3 |
| Build, `codesign --verify --deep --strict`, 59 routing checks, 256 keys × 5 tables | **Verified** |
| macOS 14–26 permission routes, legacy UI and separator hide | **Routing-tested only** via version override on 27.3 — **not yet tested on real older Macs** |
| Granted-Accessibility UI and live `AXExtrasMenuBar` inventory | **Pending** — permission was never granted during testing |
| Japanese / Korean / Russian layouts, physical trackpad scroll, old-system layouts | **Pending** — see [docs/TESTING.md](docs/TESTING.md) |

## Good to know

- **Experimental separator hide (macOS 14–26).** In **Hide Icons → Separator hiding (experimental)**, turn the switch on to push everything left of the ↔ separator off-screen. To move the boundary, turn it off, hold **⌘** and drag the separator, then turn it on again. Quitting removes the separator and restores all icons. It cannot hide individual items; system icons left of the divider are hidden too.
- **Future macOS updates.** The native visibility framework is re-probed at every launch; if it disappears after an OS update, the app falls back to the separator method (non-27 systems) or explains what is unavailable, without a reinstall. A future macOS that changes private APIs or pane names may still need an app update; the permission card includes a fallback hint for renamed panes.
- **`≪` overflow.** With many icons, large spacing can fold items behind `≪`; lower the spacing, or hide a few icons on macOS 27.
- **Translations.** Checked for consistency, placeholders and strict no-Chinese-label rules — **not** native-reviewed.
- **Not notarized.** Releases are ad-hoc signed; the first launch may need right-click → Open or the `xattr` command above.

## Docs

- [Architecture](docs/ARCHITECTURE.md) — components, compatibility routing, spacing/hiding, permission flow
- [Testing & verification](docs/TESTING.md) — what was verified, how, and every known gap
- [Troubleshooting](docs/TROUBLESHOOTING.md) — permissions per macOS, hiding, spacing, install
- [Contributing](CONTRIBUTING.md) — build, localisation, PR rules
- [Security](SECURITY.md) — permissions, local data, reporting
- [Changelog](CHANGELOG.md) — full release history
- [Version history](docs/VERSIONS.md) — archived v1.1.0–v1.4.1 builds with notes and links
- [All screenshots](docs/screenshots/) · [Website source](docs/index.html)

## Contributing & security

Issues and pull requests are welcome. Read [CONTRIBUTING.md](CONTRIBUTING.md) before opening a PR; report vulnerabilities privately as described in [SECURITY.md](SECURITY.md). If MenuBar Studio makes your menu bar a little calmer, a ⭐ or a bug report helps.

## License

[MIT](LICENSE) © 2026 MenuBar Studio contributors. Not affiliated with Apple; macOS is a trademark of Apple Inc.
