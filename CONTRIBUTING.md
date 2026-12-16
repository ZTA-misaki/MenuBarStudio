# Contributing to MenuBar Studio

Thanks for taking the time to help. MenuBar Studio is a small, deliberately narrow macOS 27 utility; focused fixes and well-tested additions are welcome. This guide covers development setup, code conventions, the testing we expect, and what to put in a bug report or pull request.

By contributing, you agree that your contributions are licensed under the project's [MIT License](LICENSE).

## Before you start

- Read the [README](README.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) and [docs/TESTING.md](docs/TESTING.md). The architecture doc explains why hiding pauses for blockers and why spacing restarts apps; the testing doc explains what has and has not been verified.
- Search existing issues and pull requests before opening a new one.
- **Security issues must not be filed as public issues.** Follow [SECURITY.md](SECURITY.md).
- Be respectful and constructive in issues, reviews and discussions. Harassment, personal attacks and discrimination are not tolerated in any project space. Maintainers may edit, lock or close contributions that violate this expectation.

## Development setup

**Requirements**

- macOS 27 on Apple Silicon (tested on macOS 27.3).
- Xcode Command Line Tools: `xcode-select --install`. The build was tested with Swift 6.4.4 and Apple clang 21. No full Xcode installation or Xcode project is used.
- Nothing else for the app itself: there are no third-party dependencies and no package manager.
- Optional, only for regenerating the icon: Python 3.9+, `numpy` (≥ 1.24), `Pillow` (≥ 10), and `iconutil` from the Command Line Tools. See [tools/README.md](tools/README.md).

```bash
# Clone your fork, then from the repository root:
./Scripts/build.sh            # compiles Sources/ → dist/MenuBar Studio.app (ad-hoc signed)
open "dist/MenuBar Studio.app"
./Scripts/install.sh          # builds, quits a running copy, installs to /Applications and launches
```

**For testing hiding, install the app into `/Applications`.** macOS 27 hides apps running from elsewhere while hiding is active, and MenuBar Studio pauses hiding when it detects that it is not in `/Applications`. Running `dist/MenuBar Studio.app` directly is fine for spacing and UI work, but you will hit the own-app blocker as soon as you try to hide something.

**Re-add Accessibility after rebuilding.** Builds are ad-hoc signed, so macOS may treat a rebuilt binary as a new app and the existing grant may no longer apply. If the permission card returns after a rebuild, remove any stale entry with the **−** button and add the new build again under **系统与 App 保护覆盖** with **+ → 覆盖系统保护** (on macOS 27.3 there is no per-app switch for this list).

**No CI, no automated tests.** There is no CI workflow and no unit-test target. You are responsible for running the relevant manual checks and saying what you ran. Do not commit `dist/`, `.build/` or zip artifacts.

### Build details

- `Scripts/build.sh` compiles `Sources/Services/VisibilityShim.m` with `clang -fobjc-arc -O2`, compiles all `Sources/**/*.swift` in sorted order with `swiftc -swift-version 5 -O -target arm64-apple-macos27.0 -import-objc-header Sources/Services/VisibilityShim.h`, links the object, copies `Resources/Info.plist` and icon files into the bundle, and ad-hoc signs it. It does not notarize.
- New `.swift` files under `Sources/` are picked up automatically. New resources are not: add explicit copy steps to `Scripts/build.sh` if you add one.
- The SDK's `@State` is a Swift macro whose plugin is not shipped with the Command Line Tools. Views therefore store the underlying wrapper explicitly (`private var _foo = State<Bool>(wrappedValue: false)`) and expose a computed property. Do not introduce `@State`; it will not compile in the supported toolchain.
- Regenerate the icon with `python3 tools/generate_icon.py --proof` (writes `Resources/Icon/*` and `tools/icon-proof.png`), then run `./Scripts/build.sh` again.

## Code layout

| Path | What lives there |
| --- | --- |
| `Sources/Models/AppModel.swift` | `@MainActor` app state: spacing sliders and phases, hidden sets, Accessibility state, inventory, candidates, blockers, persistence |
| `Sources/Models/SystemItem.swift` | The 9 numeric system items and 4 system component groups (the only intentionally hard-coded app/ID data) |
| `Sources/Services/MenuBarInventory.swift` | Parallel `AXExtrasMenuBar` scan, owner/unreadable/unnameable classification, outside-Applications check |
| `Sources/Services/MenuBarAppDetector.swift` | Candidate lists from the inventory, fallback heuristic, picker list |
| `Sources/Services/SpacingService.swift` | Host preference write, parallel relaunch with grace and settle |
| `Sources/Services/HostPreferences.swift` | `CFPreferences` access to `NSStatusItemSpacing` / `NSStatusItemSelectionPadding` |
| `Sources/Services/VisibilityService.swift` + `VisibilityShim.h/.m` | Hiding assertion lifecycle and the private-framework bridge |
| `Sources/Services/AccessibilityPermission.swift`, `Shell.swift` | AX trust, grant request and permission-pane URL; timed `/usr/bin/open` helper |
| `Sources/Views/*.swift` | SwiftUI pages and shared components |
| `Sources/AppDelegate.swift` | Window, status item, menus, lifecycle |
| `Resources/`, `Scripts/`, `tools/`, `docs/` | Bundle metadata and icons, build/install scripts, icon generator, documentation and screenshots |

For an explanation of how the pieces fit together (inventory pipeline, allow-list, blockers, threading, timeouts, persistence keys), see [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Coding conventions

**General**

- Swift 5 language mode (`-swift-version 5`), four-space indentation, LF line endings, UTF-8. ObjC and shell files follow the surrounding style. The repository has an `.editorconfig`.
- No third-party dependencies, no networking, no telemetry, no update check. If you believe a new dependency is unavoidable, open an issue first and explain why the standard frameworks are not enough.
- Source code comments are in English. UI strings are **Simplified Chinese** today; keep new user-facing strings in Simplified Chinese and match the existing tone (short, direct, actionable). Do not introduce an ad-hoc localization layer as part of an unrelated change.
- Keep comments about *why* (constraints, platform quirks, safety), not line-by-line narration. Avoid TODOs without an issue reference.
- Do not commit generated artefacts (`dist/`, `.build/`, zips) or personal paths.

**State and threading**

- `AppModel` is `@MainActor` and is the single source of truth. Mutate user-visible state through its methods, not directly from views. Keep `@Published private(set)` for state views should not write.
- UI state, candidate refresh, blocker evaluation and `NSWorkspace` reads belong on the main actor. Long work (the AX scan, relaunch waits) belongs off it. Keep timeouts bounded and use generation counters for results that can arrive stale (see `inventoryGeneration` and `VisibilityService.generation`).
- Use structured concurrency (`Task`, `TaskGroup`) for new asynchronous work rather than ad-hoc detached queues, unless you are in the scan where `concurrentPerform` is intentional.

**Discovery and safety**

- Do not hard-code third-party app names, bundle IDs, or item counts. Third-party owners must come from the inventory (trusted) or the generic `LSUIElement`/accessory heuristic (fallback). `SystemItem` and `SystemExtra` are the deliberate exceptions.
- Anything that depends on Accessibility must handle both the granted and the untrusted fallback path, and must react when trust is granted or revoked without restarting the app (`checkAccessibilityStatus`).
- If you change hiding behaviour, re-check `visibilityBlockers()` and its messages in `AppModel`, `HidePage`, `RootView` (sidebar) and `AboutPage` (status). Hiding must never be partially applied when a blocker exists: release the assertion, keep every icon visible, explain why in the UI.
- Keep the allow-list logic in `applyVisibilityNow` conservative. If a new category of menu bar items cannot be represented as a bundle or numeric ID, it likely needs a blocker rather than a guess.
- Restart rules: target only real third-party owners, restart each bundle at most once, run participants in parallel, keep the waits bounded, and report failures truthfully. Do not add Weather, the input menu or other Apple system agents to restarts — launchd throttles them.
- Never read window contents, keystrokes, screen contents or the clipboard. Accessibility is read-only and limited to menu bar structure. Do not add networking code.
- Objective-C in `VisibilityShim.m` must remain limited to the private-API boundary; wrap runtime calls in `@try/@catch`, validate availability first, and keep the failure mode "unavailable", not a crash.

**Persistence and UI**

- New `UserDefaults` keys belong in `persistAll()` where applicable, must be listed in the persistence table in `docs/ARCHITECTURE.md`, and must be cleared by the reset instructions in `docs/TROUBLESHOOTING.md` (which delete the whole domain, so keys on `UserDefaults.standard` are covered automatically). Do not persist inventory snapshots, menu bar item titles or accessibility content.
- Reuse `Theme`, `Components` and existing accessibility identifiers; add an identifier for new interactive controls. Give new controls a clear accessibility label/value where the default is not descriptive.
- Keep the window usable at its minimum size (940×660 content; 960×700 window) and do not break the two-page layout or the Simplified Chinese copy.
- Do not change the bundle identifier (`com.zta.MenuBarStudio`) or the product name (`MenuBar Studio`); the display name is `菜单栏工坊`.

## Testing

There is no automated suite or CI. Before opening a PR, run the checks relevant to your change and describe them. [docs/TESTING.md](docs/TESTING.md) has the full evidence record and a repeatable checklist; the short version:

- **Build and launch** from `/Applications` (use `./Scripts/install.sh`).
- **Both permission states.** Test with Accessibility granted *and* not granted. On macOS 27.3, granting means adding the app under **系统与 App 保护覆盖** (System & App Protection Override) with **+ → 覆盖系统保护** (not 选择 Apps) — five warnings, allow, Mac password, 修改设置; revoking means removing the entry with **−**. Both should take effect within ~2 s without a restart. If you cannot perform the actual grant on your test machine, say so and at least check the card: **重新检查** must show a timestamped feedback line, **打开授权设置…** must open the correct pane, and returning to the app must refresh the feedback.
- **Spacing:** change 0 / 6 / 16 pt through the UI; confirm the preference is written and the menu bar layout changes; check exclusion chips, auto-apply off + `立即应用`, `恢复初始值`, and the failure message when an app cannot be restarted.
- **Hiding:** system items, a multi-icon app, combined selections, `全部显示`, quit/relaunch re-apply. With Accessibility granted: an app running outside `/Applications` should pause hiding and list the reason; marking that app hidden should let hiding proceed; an unnameable item should pause hiding with its message; clearing the cause should retry.
- **Fresh-install path:** no stored settings, no Accessibility — the permission card should appear on both pages with the macOS 27.3 steps, both buttons should give visible feedback, and the fallback list should be usable. If you can, also perform a fresh grant via **+ → 覆盖系统保护** and confirm the inventory loads without a restart.
- **No regressions** in the menu bar icon (left-click toggle, right-click menu), persistence, and the About page status.
- **Leave the machine as you found it:** return spacing to 0 / 0, reveal all icons, quit the app, and remove any test probe. Cleanup commands are in [docs/TESTING.md](docs/TESTING.md#9-cleanup-and-reset).

If you cannot test a path (for example, you cannot grant Accessibility on your test machine — on macOS 27.3 that requires the Mac password and five confirmation dialogs), say so explicitly in the PR. "Implemented and logic-reviewed, not live-tested" is acceptable when stated; claiming live verification you did not do is not. For Accessibility-inventory work, please add or update the checklist in `docs/TESTING.md` and describe what a maintainer should verify live.

## Bug reports

Open an issue with the **Bug report** form (`.github/ISSUE_TEMPLATE/bug_report.yml`). Useful reports include:

- **App version and build** (About page, or `CFBundleShortVersionString` / `CFBundleVersion` from `Info.plist`).
- **macOS version and build** — the output of `sw_vers` (for example `27.3`, build `26C62`).
- **Chip** — Apple Silicon model family; no serial numbers or other identifiers.
- **Accessibility permission state** — granted or not. This changes which discovery and blocker logic runs.
- **Your menu bar layout** — roughly how many items are visible, which apps have several icons, whether any menu bar app runs outside `/Applications` (including helpers in `Application Support`), and whether you use a notch, an external display or a scaled resolution.
- **Steps to reproduce**, expected behaviour and what actually happened. Note whether it reproduces after quitting and reopening the app, and in both permission states if possible.
- **Evidence** — menu bar screenshots (before/after), the exact error text shown in the app, and relevant lines from `defaults read com.zta.MenuBarStudio` and `defaults -currentHost read -globalDomain | grep -E 'NSStatusItem(Spacing|SelectionPadding)'`.
- **What you already tried** from [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md).

Redact personal information from screenshots and `defaults` output before posting — menu bar names, window titles, device names and account paths can be identifying. Do not include secrets. For security issues, use [SECURITY.md](SECURITY.md) instead of a public issue.

## Feature requests

Use the **Feature request** form. Describe the problem you are trying to solve and why the existing behaviour is insufficient. Keep in mind the project's constraints: macOS 27 and Apple Silicon only, no third-party dependencies, no network or telemetry, ad-hoc signed, and hiding depends on a private system API. Features that require per-icon hiding inside one app, persistent background hiding after quit, or changes to system icon spacing are not possible with the current mechanism and would need a design discussion first.

## Pull requests

- Branch from the default branch and keep each PR focused on one logical change. Link the issue it addresses (`Fixes #123` or `Refs #123`).
- Write commit messages in the imperative mood with a short subject (for example `Report failed restarts in the spacing status line`). Keep unrelated formatting changes out of feature PRs.
- Before opening:
  - `./Scripts/build.sh` succeeds with no new warnings you introduced.
  - You ran the relevant manual checks and list them in the PR description, including the macOS build, chip, and whether Accessibility was granted or fallback for each.
  - [CHANGELOG.md](CHANGELOG.md) has an entry under `[Unreleased]` for user-visible changes (Added / Changed / Fixed / Security, following Keep a Changelog).
  - Affected docs are updated: README(s), `docs/ARCHITECTURE.md` for design or persistence changes, `docs/TESTING.md` for evidence/checklist changes, `docs/TROUBLESHOOTING.md` for new failure modes.
  - No `dist/`, `.build/`, zip or personal files are included; `git status` shows only intended files.
- If the change affects the UI, include before/after screenshots captured on macOS 27.3 with the Simplified Chinese UI. Update files under `docs/screenshots/` if you are refreshing them; keep them free of personal information. Do not edit `.github/ISSUE_TEMPLATE/**` to route around the forms.
- The PR template lists the same checklist. In the description, call out risk, limitations and anything you could not test.
- Maintainers review for correctness, safety and scope. Review may request changes, a smaller diff, or additional manual evidence. There is no CLA; contributions are accepted under the MIT License.

### Cutting a release (maintainers)

1. Move `[Unreleased]` entries into a dated version section in `CHANGELOG.md`.
2. Bump `CFBundleShortVersionString` and `CFBundleVersion` in `Resources/Info.plist`; keep `LSMinimumSystemVersion` at `27.0` unless support changes.
3. `./Scripts/build.sh`, verify with `codesign --verify --deep --strict --verbose=2 "dist/MenuBar Studio.app"`, run the checklist in [docs/TESTING.md](docs/TESTING.md), and restore the test machine.
4. Zip `MenuBar Studio.app` and attach it to a GitHub Release with the changelog excerpt. Do not commit the zip. Note in the release that builds are ad-hoc signed and not notarized.

## Code of conduct

Treat everyone with respect. Assume good faith, critique the work rather than the person, and keep discussions on topic. Harassment, discrimination, doxxing and publishing others' private information are not acceptable. Maintainers may remove comments, close issues or block contributors who violate these expectations. Report serious concerns privately through GitHub's repository reporting tools rather than in a public thread; for security matters use [SECURITY.md](SECURITY.md).
