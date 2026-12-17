## Summary

<!-- What does this PR change, and why? Link the issue: Fixes #123 / Refs #123 -->

## How this was tested

<!-- Manual testing only: there is no automated suite or CI. State what you ran and what you could not test. -->

- macOS version/build, chip, app version/build:
- Interface language(s) tested:
- Accessibility state(s) tested: <!-- granted / fallback; macOS 27.3 grant = + and 覆盖系统保护 (not 选择 Apps) -->
- Ran from `/Applications`?
- Real mouse clicks on the Spacing permission card (not only `AXPress`)?
- Non-Chinese permission cards checked for Chinese labels (which languages)?
- Scroll checked: Icon Spacing as smooth as Hide Icons? Any temporary probe removed?

## Checklist

- [ ] `./Scripts/build.sh` succeeds; app launches from `/Applications` and quits cleanly.
- [ ] Spacing (0 / 6 / 16, chips, auto-apply off + 立即应用, 恢复初始值) and/or hiding (system item, multi-icon app, 全部显示, quit/relaunch, blockers) tested as applicable.
- [ ] Permission card: 重新检查 shows timestamped feedback and 打开授权设置… opens the 27.3 pane with real mouse clicks on the Spacing page; the **为什么需要辅助功能？** disclosure expands/collapses; the Hide page also works; no prompt API.
- [ ] Languages: switcher stays top-right only; permission/About labels are fully target-language (en/ko/ru: 0 Han & 0 CJK punctuation; ja: official labels, no Chinese); `python3 Scripts/check_localization.py` passes 5 × 219 keys.
- [ ] No `repeatForever` or continuous animation inside `ScrollView` content; decorative/glow layers stay `.allowsHitTesting(false)`.
- [ ] [CHANGELOG.md](../CHANGELOG.md) updated under `[Unreleased]`; docs updated (README(s), ARCHITECTURE, TESTING, TROUBLESHOOTING as needed).
- [ ] No `dist/`, `.build/`, DMG/zip or personal paths; UI screenshots updated if needed (no personal information).
- [ ] If packaging changed: `Scripts/package_dmg.sh` builds the DMG (UDZO, HFS+; app + `Applications` symlink + `安装说明.txt`); the mounted DMG and `SHA256SUMS.txt` are verified; the zip remains available.
- [ ] Test machine restored: spacing 0 / 0, all icons visible, no probes; contributions are MIT-licensed and follow the code of conduct.

## Not tested / risk

<!-- e.g. "Live AX inventory not testable — no Accessibility grant." / "Inactive-window first click not automated." / private-API impact. -->

## Screenshots / evidence

<!-- For UI changes: before/after captured on macOS 27.3. Remove personal information from the menu bar. -->
