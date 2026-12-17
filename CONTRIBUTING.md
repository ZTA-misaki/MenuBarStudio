# Contributing

Thanks for helping. MenuBar Studio is intentionally small: macOS 27 + Apple Silicon only, no third-party dependencies, no network, no telemetry. Read [ARCHITECTURE.md](docs/ARCHITECTURE.md) before touching spacing, hiding or permission code.

## Build and run

```bash
# macOS 27, Apple Silicon, Xcode Command Line Tools
./Scripts/build.sh     # → dist/MenuBar Studio.app
./Scripts/install.sh   # build, install to /Applications, launch
./Scripts/package_dmg.sh  # → dist/MenuBar Studio <version>.dmg (UDZO, HFS+)
python3 Scripts/check_localization.py
```

- `Sources/` holds the complete implementation; there is no Xcode project or package manager. `Resources/Info.plist`, `Resources/Icon/` and `Resources/Localization/` feed the bundle. `Scripts/` builds and validates; `tools/` regenerates the icon.
- Do not commit `dist/`, `.build/`, DMG or zip artifacts; binaries belong in Releases. Do not change the bundle ID (`com.zta.MenuBarStudio`) or product name (`MenuBar Studio`).
- **Website:** the GitHub Pages landing page is plain HTML/CSS/JS in `docs/index.html` + `docs/assets/` (no build step). Pages serves it from `main` / `docs`; keep it short, static and keep the GitHub project link visible. Preview with `python3 -m http.server 8765 --directory docs`.

## Code rules

- `AppModel` is `@MainActor`; keep user-visible state and mutations there. Services are stateless or own their own assertion handle.
- **Discover, don't assume.** No hard-coded third-party app names, bundle IDs or icon counts. `MenuBarInventory` is the source of truth; fallback is a guess.
- **Never over-hide.** If the visible menu bar cannot be represented safely, release the assertion and keep every icon visible. Blocker checks, allow-list computation and error display must stay in sync.
- **Report honestly.** Failures, unavailable private APIs and blockers are user-visible; never swallow them.
- **Release what you take.** Hiding is held only while running and released on quit, crash or 全部显示. Spacing is a host preference and persists by design.
- **No third-party code, no network.** The only deliberate subprocess is `/usr/bin/open` for relaunching apps.
- **Hit testing:** `.clipShape` clips drawing, not clicks. Purely decorative layers (e.g. `MenuBarPreview`) must be `.allowsHitTesting(false)`; verify with real mouse clicks on the Spacing permission card, not only `AXPress`.
- **Scroll performance:** do **not** put `repeatForever` or other continuous animations inside scroll content (`SpacingPage` / `HidePage` ScrollViews). The 1.2.2→1.3.0 jank came from a pulsing `StatusDot` in the preview footer; it is now a static dot. If you measure with a temporary probe, remove it before opening the PR.
- **Persistence:** new `UserDefaults`/host keys belong in the persistence notes and the reset commands in [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md). Never persist menu bar item titles or inventory contents.

## Localization

- Five tables in `Resources/Localization/`: `zh-Hans`, `en`, `ja`, `ko`, `ru` — **219 keys each**, keyed by the original Simplified Chinese UI string. `zh-Hans` is the source; keys are never translated.
- Add every new UI string to all five tables. Use `"…".localized`, `model.t("…")`, `model.tf("… %1$d …", n)`; do not interpolate values into keys or hard-code UI text.
- **Fully target-language permission content (since 1.2.2):** use the real macOS 27.3 System Settings names for the language — never Chinese labels, “Chinese UI” notes or Chinese parentheses. Sources: the installed `SecurityPrivacyExtension.appex/Contents/Resources/Localizable.loctable` and Apple's localized support pages (`support.apple.com/{en-us,ja-jp,ko-kr,ru-ru}/149699`). en/ko/ru values must contain **zero Han characters and zero CJK punctuation**; ja may use kanji, kana and Japanese punctuation but no listed Chinese labels. Keys stay Chinese.
- Dynamic state (`SpacingApplyNote`, `SpacingPhase.failed(Int)`, `AccessibilityFeedback`, blockers) stays structured and is rendered from the current language, so a switch re-renders it.
- The top-right `LanguageSwitcher` is the only language setting: no sidebar entry, page or menu item. Switching applies immediately and persists to `appLanguage`; AppKit menus, title and tooltip refresh on `.appLanguageDidChange`.
- Run `python3 Scripts/check_localization.py`; it verifies consistency and the no-Chinese rules, not wording quality. Native-speaker review is welcome.

## Testing before a PR

There is no automated suite or CI. [docs/TESTING.md](docs/TESTING.md) is the evidence record and checklist; the short version:

- Build and run from `/Applications`; confirm launch and quit are clean.
- **Permission card:** with real mouse clicks on the Spacing page (not just `AXPress`), 重新检查 shows timestamped feedback and 打开授权设置… opens the 27.3 pane; the disclosure expands; the Hide page buttons also work. If you cannot grant Accessibility, say so; grant/revoke and live AX inventory need a real grant.
- **Spacing:** 0 / 6 / 16 pt, exclusion chip, auto-apply off + 立即应用, 恢复初始值; only third-party owners restart.
- **Hiding:** system item, multi-icon app, combined selections, 全部显示, quit/relaunch, and blocker cases (outside `/Applications`, unreadable, unnameable) — if you can grant permission.
- **Languages:** switch through the affected languages; check the permission card is fully target-language and labels use real macOS names; run the checker.
- **Scroll:** Icon Spacing should feel as smooth as Hide Icons; no continuous animation in scroll content.
- Leave the machine restored: spacing 0 / 0, all icons visible, no probes. Say what you did not test; "implemented and logic-reviewed, not live-tested" is fine when stated.

## Bug reports and PRs

- Bug reports: use the issue form; include version/build, macOS build, chip, language, Accessibility state, steps, actual result and redacted diagnostics. Security issues go through [SECURITY.md](SECURITY.md), not public issues.
- PRs: one logical change; update [CHANGELOG.md](CHANGELOG.md) under `[Unreleased]`; update docs in the same PR; add before/after screenshots for UI changes. The PR template has the checklist.
- Release steps: move `[Unreleased]` to a dated section, bump `CFBundleShortVersionString`/`CFBundleVersion` in `Resources/Info.plist`, run the checker + build + checklist, run `Scripts/package_dmg.sh`, mount/verify the DMG (app, `Applications` symlink, install notes) and check `SHA256SUMS.txt`, then attach the DMG (primary), zip and checksums to a GitHub Release (never commit these artifacts).
- Be respectful; contributions are MIT-licensed.

## Code of conduct

Treat everyone with respect. Critique the work, not the person. No harassment, discrimination, doxxing or publishing private information. Report serious concerns privately through GitHub's reporting tools; security issues via [SECURITY.md](SECURITY.md).
