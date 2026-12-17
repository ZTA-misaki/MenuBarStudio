# Testing and verification

MenuBar Studio has no automated test suite or CI. This page records the latest verification (v1.3.0–v1.3.1), the evidence behind it, and what remains unverified. Release-by-release history lives in [CHANGELOG.md](../CHANGELOG.md).

All live tests ran on one Apple Silicon Mac, macOS 27.3 (26C62), system language zh-Hans, in **fallback mode**: Accessibility was never granted, so the live `AXExtrasMenuBar` inventory and grant/revoke transitions remain unverified.

## Environment

- App **1.3.1 (build 9)**, ad-hoc signed, run from `/Applications`; behavioural results below were measured on **1.3.0 (build 8)** — app code is identical (1.3.1 is packaging-only).
- ~14 visible menu bar items, including Stats, State and Clash; three third-party owners took part in spacing checks.
- No permission was granted at any point (`tccutil reset Accessibility com.zta.MenuBarStudio` did not help and does not add the app).
- **Scroll probe (temporary):** a local-only `ScrollProbe.swift` + launch-argument hook auto-scrolled the page's `NSScrollView` at 120 Hz for 10 s and recorded `CADisplayLink` frame intervals. It was removed before release; shipped 1.3.0/1.3.1 builds do not contain it.

### v1.3.1 packaging (build 9)

1.3.1 is packaging-only: app code, translations and screenshots are identical to 1.3.0. `Scripts/package_dmg.sh` builds `MenuBar-Studio-1.3.1.dmg` from `dist/MenuBar Studio.app` with `hdiutil` (UDZO, HFS+); the mounted volume contains `MenuBar Studio.app`, an `Applications` symlink and `安装说明.txt`. The DMG is mounted and verified, and hashes are checked against `SHA256SUMS.txt`; the zip remains an alternative. Behavioural results from 1.3.0 remain valid.

## Manual checklist

- [ ] `./Scripts/build.sh` succeeds; the app launches from `/Applications` and quits cleanly.
- [ ] Spacing: 0 / 6 / 16 pt via the sliders; values written to host preferences; only third-party owners restart; exclude chip; auto-apply off + 立即应用; 恢复初始值.
- [ ] Hiding: system item, multi-icon app, combined selections; 全部显示; quit/relaunch; blockers (own app outside `/Applications`, visible/unreadable outside apps, unnameable items) pause hiding and explain why.
- [ ] Permission card: compact 3-step layout; **为什么需要辅助功能？** expands/collapses; 打开授权设置… opens `系统与 App 保护覆盖`; 重新检查 shows timestamped feedback; both buttons work with **real mouse clicks** on the Spacing page (not only `AXPress`).
- [ ] Languages: top-right switcher only; five languages apply immediately and persist; non-Chinese cards contain no Chinese labels (en/ko/ru: 0 Han & 0 CJK punctuation; ja: official labels).
- [ ] Scroll: Icon Spacing at least as smooth as Hide Icons; no continuous animation inside scroll content.
- [ ] `python3 Scripts/check_localization.py`: 5 × 219 keys pass.
- [ ] Test machine restored: spacing 0 / 0, all icons visible, probes removed.

## Latest results — v1.3.0 (build 8; behaviour unchanged in 1.3.1)

### Scroll smoothness (live; temporary probe removed before release)

| Page / build | Frames / 10 s | Mean | p95 | Max | >20 ms | >33 ms |
| --- | --- | --- | --- | --- | --- | --- |
| Icon Spacing, before fix | 393 | 25.47 ms | 48.22 ms | 61.78 ms | 255 | 132 |
| Hide Icons (comparison) | 1200 | 8.33 ms | 9.11 ms | 11.87 ms | 0 | 0 |
| Icon Spacing, fixed (release build) | 1199 | 8.34 ms | 8.83 ms | 16.65 ms | 0 | 0 |

- **Root cause:** the pulsing `StatusDot` in the preview footer used `withAnimation(.easeOut(duration: 1.9).repeatForever(autoreverses: false))` inside the ScrollView content. It kept invalidating the scroll-content layers every frame; `sample` showed heavy main-thread software rasterisation (`CABackingStoreUpdate_` → `ripc_DrawShading` → `rgba64_image_mark` / `rgba64_shade_axial_RGB`), made expensive by the preview's `.blur(85–95)` glows and shadows.
- **Experiments:** replacing the three blurred circles with radial gradients (no blur) barely helped (mean 23.98 ms); replacing the preview-footer pulsing dot with a **static green dot** gave 1200 frames / 8.33 ms / 0 drops. Restoring the original blurred glows with the static dot still gave 1200 frames / 8.33 ms / 0 drops — so the look was kept.
- **Fix:** the preview footer uses a static green dot; the sidebar `StatusDot` pulse (outside the ScrollView) is unchanged. No layout change.
- **Probe removed:** `ScrollProbe.swift` and its `AppDelegate` hook are not part of 1.3.0. Numbers are from one machine and one scroll range; they are evidence, not a benchmark.

### Compact permission card (live)

- Chinese card height **~311 px**, down from **~516 px** in 1.2.2 (~40% shorter).
- The card shows: short title + 推荐 badge, one-line subtitle, short note, **3 steps**, the two buttons, short feedback, and a collapsed **为什么需要辅助功能？** disclosure. The long explanation opens on click and collapses again (toggled in zh and en).
- Old long intro, 4-step copy and long feedback are not shown by default; their keys remain unused in the tables.
- Feedback: `已打开设置页，请按上方步骤操作。` / `尚未检测到授权（HH:mm:ss 检查）· 请按上方步骤操作。`
- **All five languages checked live:** switched through zh-Hans / en / ja / ko / ru. Visible permission-card text in en/ko/ru contains **0 Han characters and 0 CJK punctuation**; ja shows the official Japanese labels and no Chinese; zh-Hans shows the new short Chinese copy. Fresh screenshots are in `docs/screenshots/` — `permission-card-languages.png` is the 2076×1018 four-language montage (en/ja/ko/ru).

### Real mouse clicks (1.3.0 re-check)

- **重新检查:** a real system click ran the action and showed `尚未检测到授权（14:08:45 检查）· 请按上方步骤操作。`.
- **打开授权设置…:** a real system click opened the pane; the settings process appeared after **~137 ms**, the pane title `系统与App保护覆盖` was confirmed after loading (~2.6 s), and the card showed `已打开设置页，请按上方步骤操作。`.
- The 1.2.1 hit-test guard is retained (`MenuBarPreview.allowsHitTesting(false)`); `FirstClickWindow` handles an inactive first click (code-reviewed only; real clicks were tested on an active/key window).

### Localisation and tables (219 keys)

- `python3 Scripts/check_localization.py`: all five tables have **219/219 keys**, identical key sets, matching placeholder multisets, no empty values, no stray `%`; en/ko/ru values contain **zero Han characters and zero CJK punctuation**; ja values contain no listed Chinese labels/notes. This includes the long explanation reused in the disclosure.
- The 1.2.2 live check of the permission guide (en/ko/ru 0 Han/0 CJK; ja official labels; real macOS 27.3 names from the installed `SecurityPrivacyExtension` localisation table and Apple's localized support pages) remains valid; the 1.3.0 card copy uses the same real labels.
- Not every page × language was inspected; translations are not native-speaker reviewed.

### Carried-forward behaviour (earlier passes, unchanged)

- **Spacing:** 0→16 sweep, 17/17 steps applied to 3 owners (~1.1 s/step on the pre-grace build; ~1.5 s for 4 apps on the final 1.1.0 build); label position moved monotonically; 0–6 pt kept all icons visible, ≥7 pt showed `≪` at ~14 icons.
- **Hiding/reveal/restore:** live in fallback mode for system items, multi-icon apps, combined selections, quit/relaunch and 全部显示; trusted-mode aggregation and blockers were exercised with a simulated snapshot, not live.
- **Permission flow:** prompt API removed (1.2.0); pane opens at the correct page via `AXPress` (~1.7 s) before the real-mouse checks; 1.2.2 localised the guide.

## Known gaps

- **Live Accessibility inventory is unverified.** The permission stayed ungranted; the grant/revoke transitions, `AXExtrasMenuBar` scan against real apps, and trusted-mode blockers were not run live. The simulated inventory is a stand-in.
- **Inactive-window first click** (`FirstClickWindow`) is not automated; real clicks ran on an active/key window.
- **Translations** were not reviewed by native speakers; the localisation checker verifies consistency and the no-Chinese-label policy, not wording quality. Not every page × language was inspected.
- **Scroll numbers** come from a temporary probe on one machine; the probe was removed before release.
- **One machine, one OS build, one chip.** Apply times, the `≪` threshold and scroll figures are observations. No parity claim across Macs, macOS 27.0–27.2 or Intel.
- **Private API:** `MenuBarClientCore` and the `MBSystemItemIdentifier` IDs may change in a future macOS.
- **Screenshots:** `docs/screenshots/` includes refreshed 1.3.0 captures (`spacing.jpg`, `about.jpg`, `hide-permission.jpg`, `languages.png`, `permission-card-languages.png`) and older gallery captures (`hide.jpg`, `menubar-*.png`).

**What would strengthen the evidence:** an actual grant/revoke pass, a live AX scan on a second Mac, native-speaker review, an inactive-window click test, and an automated UI harness.
