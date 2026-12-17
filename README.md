# MenuBar Studio · 菜单栏工坊

[English](README.md) · [简体中文](README.zh-CN.md)

**A lightweight macOS 27 menu bar manager: tune icon spacing with live preview, and hide the menu bar items you don't need.**

![MenuBar Studio — Icon Spacing page](docs/screenshots/spacing.jpg)

MenuBar Studio (菜单栏工坊) is a small, local-first SwiftUI + AppKit utility for macOS 27.

## Highlights

- **Icon spacing, live.**
  Two 0–16 pt sliders adjust third-party menu bar icon spacing and padding. The preview updates while you drag; releasing applies the value and relaunches only apps that own menu bar items.
- **Hide icons and bring them back.**
  Hide 9 built-in system items, 4 groups of system extras, or every menu bar icon of a third-party app. **全部显示** or quitting restores everything; no background daemon.
- **Five languages.**
  简体中文, English, 日本語, 한국어, Русский — switch from the top-right control; the choice is saved. The permission guide uses the real macOS 27.3 labels per language — no Chinese labels in non-Chinese cards.
- **Local-only and read-only.**
  No network, telemetry or analytics. Accessibility is used read-only for `AXExtrasMenuBar`; no Screen Recording, Input Monitoring or Full Disk Access.
- **Small and smooth.**
  Native SwiftUI/AppKit, no third-party dependencies. The Icon Spacing page scrolls as smoothly as Hide Icons.

## Requirements

- **macOS 27** (tested on 27.3) on **Apple Silicon** — Intel Macs, Windows and Linux are not supported.
- **Accessibility** for automatic discovery; spacing and hiding still work without it in fallback mode.
- **Xcode Command Line Tools** to build from source.

## Install

**From a release.** Download the latest zip from this repository's **Releases** page, unzip it and drag `MenuBar Studio.app` into `/Applications`. Releases are ad-hoc signed and **not notarized**: on first launch, right-click the app → **Open** (or run `xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"`). Run the app from `/Applications`.

**From source.**

```bash
./Scripts/build.sh     # → dist/MenuBar Studio.app
./Scripts/install.sh   # build, install to /Applications, launch
```

## First run

MenuBar Studio uses Accessibility read-only to group and count menu bar items per app. On macOS 27.3, macOS no longer prompts: click **打开授权设置…** on the card and follow its **three short steps** — **+** under **系统与 App 保护覆盖**, choose 菜单栏工坊, then **覆盖系统保护** (not **选择 Apps**). The full explanation sits behind the collapsed **为什么需要辅助功能？** disclosure.

Without the grant, the app runs in a limited **fallback mode**: spacing and hiding still work, and the app list is estimated from running apps. Walkthrough and traps: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

## Languages

The interface is available in Simplified Chinese, English, Japanese, Korean and Russian. Switch any time from the globe control at the top right; the choice is saved. Permission labels use the real macOS 27.3 names for each language. See the [five-language comparison](docs/screenshots/languages.png).

![Permission card in English, Japanese, Korean and Russian](docs/screenshots/permission-card-languages.png)

## Good to know

- **Fallback mode.**
  Without Accessibility the app list is estimated; the permission stayed ungranted on the build machine, so live `AXExtrasMenuBar` inventory is unverified.
- **`≪` overflow.**
  With many icons, large spacing can fold items behind `≪`; lower the spacing or hide a few icons.
- **覆盖系统保护, not 选择 Apps.**
  Limited access is not enough; remove the entry with **−** and add it again if you picked wrong.
- **Private API.**
  Hiding is macOS 27 only and may break in a future macOS. Quitting restores all icons.
- **Not native-reviewed.**
  Translations are checked for consistency and no-Chinese-label rules, not by native speakers.

## What's new in 1.3.0

- **A shorter permission card.**
  Compact 3-step card, short feedback and a collapsed **为什么需要辅助功能？** disclosure; ~311 px instead of ~516 px in Chinese. All five languages updated.
- **Smooth scrolling on Icon Spacing.**
  A looping pulse inside the preview footer (in the scroll view) became a static green dot. Frame time dropped from ~25.5 ms to ~8.3 ms — on par with Hide Icons.
- **Slimmer docs.**
  This README is now a landing page; details live below. Translation tables hold 219 keys (old unused card copy remains).

## Docs

- [Architecture](docs/ARCHITECTURE.md) — components, spacing/hiding, permission flow, scroll performance
- [Testing](docs/TESTING.md) — verified behaviour, numbers, known gaps
- [Troubleshooting](docs/TROUBLESHOOTING.md) — permission, hiding, spacing, install
- [Contributing](CONTRIBUTING.md) — build, localisation, PR rules
- [Security](SECURITY.md) — permissions, local data, reporting
- [Changelog](CHANGELOG.md) — release history
- [All screenshots](docs/screenshots/)

## License

[MIT](LICENSE) © 2026 MenuBar Studio contributors. Not affiliated with Apple; macOS is a trademark of Apple Inc.
