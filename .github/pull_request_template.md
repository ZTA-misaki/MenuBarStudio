## Summary

<!-- What does this PR change, and why? Link the issue: Fixes #123 / Refs #123 -->

## What changed

<!-- Bullet the notable changes. Call out anything that affects hiding safety, Accessibility behaviour, app restarts, or persisted settings. -->

-

## How this was tested

<!-- Manual testing only: the project has no automated test suite or CI. Be specific about what you ran and what you could not test. -->

- macOS version and build:
- Chip (Apple Silicon):
- App version/build tested:
- Interface language(s) tested: <!-- e.g. zh-Hans, English, 日本語, 한국어, Русский; state which pages/languages you actually inspected -->
- Accessibility state(s) tested: <!-- granted / fallback / both; on macOS 27.3, granted = added via + and 覆盖系统保护 (not 选择 Apps) -->
- Run from `/Applications`? <!-- yes/no -->
- Menu bar setup: <!-- rough icon count, multi-icon apps, any outside-Applications app, notch/external display -->
- Real mouse clicks tested on the Spacing permission card? <!-- yes/no; not only AXPress. 1.2.0 automation missed the preview hit-test bug because AXPress bypasses hit testing -->
- Non-Chinese permission cards checked for Chinese labels (which languages)? <!-- e.g. en/ja/ko/ru; since 1.2.2 all four must be free of Chinese labels/notes; see docs/TESTING.md §10.4 -->

Checks run:

- [ ] `./Scripts/build.sh` succeeds
- [ ] Spacing: changed values through the UI and confirmed they were written and applied (0 / 6 / 16)
- [ ] Spacing: exclusion chips, auto-apply off + 立即应用, 恢复初始值
- [ ] Hiding: system item(s), multi-icon app, combined selection, 全部显示, quit/relaunch re-apply
- [ ] Both permission states (granted and fallback, including revoking at runtime if applicable)
- [ ] Permission card: real mouse clicks at the button centre on the **Icon Spacing** page (not only `AXPress`) run 重新检查 (timestamped feedback) and 打开授权设置… (opens the 27.3 pane within ~1 s, sticky `已打开…` note); the Hide page also works
- [ ] Permission card (if the card or permission flow changed): 打开授权设置… opens the 27.3 pane without the prompt API or request registration; returning to the app refreshes the feedback; first click on an inactive window is considered
- [ ] Outside-Applications blocker pauses hiding; handling/marking the app hidden lets it proceed (if applicable)
- [ ] No regression in menu bar icon behaviour, persistence or About status
- [ ] Localization (if any UI text changed): switched through the affected languages; dynamic feedback re-renders after a switch; switcher stays top-right only; all five tables pass `python3 Scripts/check_localization.py`. Permission-card/About labels are fully target-language: no Chinese labels/notes in en/ja/ko/ru; the real macOS 27.3 names are used; en/ko/ru have zero Han characters and zero CJK punctuation; ja has no Chinese labels
- [ ] Test machine restored: spacing 0 / 0, all icons visible, test probes removed

Not tested / limitations:

<!-- e.g. "Live AX inventory not testable on my machine because I could not grant Accessibility." or "Inactive-window first click not automated." -->

## Screenshots / evidence

<!-- For UI changes: before/after, captured on macOS 27.3 in the default Simplified Chinese UI and any language whose copy/layout changed. Remove personal information from the menu bar. -->

## Checklist

- [ ] The change is focused and I have read [CONTRIBUTING.md](../CONTRIBUTING.md) and [docs/ARCHITECTURE.md](../docs/ARCHITECTURE.md).
- [ ] No third-party dependencies, networking, telemetry or read access beyond menu bar structure were added.
- [ ] No third-party app names, bundle IDs or item counts are hard-coded.
- [ ] Accessibility-dependent code handles the untrusted fallback and runtime grant/revoke.
- [ ] If hiding behaviour changed: blockers were re-checked and UI copy (hide page, banner, sidebar, About) updated; hiding never applies partially when blocked.
- [ ] If spacing/restart behaviour changed: only real third-party owners are restarted, once per bundle, in parallel, with bounded waits and honest failure reporting; system agents are not restarted.
- [ ] If UI strings changed: new keys added to all five `Resources/Localization/*.json` tables; native language names untranslated; macOS system labels are the real target-language names (from the installed 27.3 localisation table / Apple's localized support pages, never Chinese labels or “Chinese UI” notes in non-Chinese tables); the top-right switcher remains the only language setting (no sidebar/page/menu entry).
- [ ] If decorative/glow/overlay views were added or changed: they cannot intercept clicks (`.allowsHitTesting(false)` or equivalent); verified with real mouse input on the Spacing permission card.
- [ ] New persisted keys are added to the persistence documentation and reset path; no item titles or inventory content persisted.
- [ ] [CHANGELOG.md](../CHANGELOG.md) updated under `[Unreleased]`.
- [ ] Docs updated: README(s), `docs/ARCHITECTURE.md`, `docs/TESTING.md`, `docs/TROUBLESHOOTING.md` as applicable.
- [ ] No `dist/`, `.build/`, zip artefacts or personal paths are included; `git status` is clean apart from intended changes.
- [ ] For UI changes: screenshots updated/provided (permission-card localisation: include `permission-card-languages.png` or an equivalent four-language capture); all five translation tables updated with key/placeholder parity and `python3 Scripts/check_localization.py` passes.
- [ ] I agree my contributions are licensed under the project's MIT License and follow its code of conduct expectations.

## Risk and release notes

<!-- Anything reviewers should watch for, migration impact, private-API risk, or follow-up work. -->
