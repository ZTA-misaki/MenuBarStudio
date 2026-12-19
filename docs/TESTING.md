# Testing and verification

MenuBar Studio has no CI. This page records the latest verification (v1.4.1) plus the historical v1.4.0 record below, the evidence behind it, and what remains unverified. Release-by-release history lives in [CHANGELOG.md](../CHANGELOG.md).

All live tests ran on one Apple Silicon Mac, **macOS 27.3 (26C62)**, system language zh-Hans, in **fallback mode**: Accessibility was never granted. macOS 14–26 behaviour was exercised by **version override on this same 27.3 Mac** (see below), not on real older systems.

## Environment

- App **1.4.1 (build 11)**, ad-hoc signed, run from `/Applications`; `LC_BUILD_VERSION minos 14.0`, SDK 27.3. The single-page interaction pass was first run on 1.4.0 build 10 of the same source; after the version bump 1.4.1 was rebuilt/reinstalled and re-verified for launch, hide/reveal, permission steps and fresh screenshots.
- ~14 visible menu bar items; no Accessibility grant at any point; `AXExtrasMenuBar` inventory remains unverified live.
- **Version override (QA only):** `defaults write com.zta.MenuBarStudio qaOSOverride -string 26.6` (or `27.2`) and relaunch; cleared with `defaults delete … qaOSOverride`. A 26.6 override on 27.3 also forces the native visibility backend off (it is only available on 27+), so the legacy path can be exercised. No override is set in a released/default state.
- Screenshots: the earlier separate-page captures (`spacing.jpg`, `about.jpg`, `hide-permission.jpg`, `hide.jpg`) and `permission-card-languages.png` / `languages.png` are from before the 1.4.1 single-page refresh and are kept as historical captures. Full 1.4.1 captures: `dashboard.jpg`, `dashboard-hidden.jpg`, `dashboard-lower.jpg`, `permission-steps.jpg` (1666×960 source → 1600×922, showing 1.4.1 in the header/About card) — used by the README and archive. **Landing-page highlight close-ups** (cropped from the 960×700 1.4.1 captures): `highlight-hero.jpg` (12 pt applied + battery hidden, both main cards), `highlight-spacing.jpg` (spacing card: 12 pt, applied to 5 apps), `highlight-hide.jpg` (hide header + system grid with battery hidden and 全部显示), `highlight-permission.jpg` (macOS 27.3-matched three-step guide expanded). Bilingual image sets were added on 2026-12-20: `docs/assets/og-cover.jpg` + `og-cover-en.jpg` (1200×630 social cards), `docs/assets/readme-banner.jpg` + `readme-banner-en.jpg` (1600×840 README banners), and `docs/screenshots/` (zh) + `docs/screenshots/en/` (English UI captures) for the README and landing page.

## v1.4.1 verification — Selection Padding removed + single-page UI refresh

MenuBar Studio **1.4.1 / build 11** (2026-12-17) removes the ineffective **选中边距 / Selection Padding** control and the redundant **live-preview widget**, and redesigns the app into a **single-page dashboard**. It is the current Release; 1.4.0 remains available with the old multi-page UI for comparison/rollback.

### Source & static checks

- **Selection Padding gone:** `padding`, `initialPadding`, `appliedPadding`, `setPadding`, `paddingRow`, `paddingRange`, `paddingKey`, `CurrentValues.padding/paddingWasSet` are removed; spacing is a single 0–16 pt slider. The app no longer writes `NSStatusItemSelectionPadding`. At launch it deletes a leftover host `NSStatusItemSelectionPadding` value and `initialPadding` default while keeping `NSStatusItemSpacing`.
- **Live preview gone:** `MenuBarPreview`, `PreviewSample`, the “拖动即预览” badge and the preview-only localisation keys are removed. `grep -rn "预览\|Preview" Sources` returns nothing; no preview widget exists in the layout or AX tree.
- **Single page:** `AppTab` / `currentTab` / `SidebarItem` / old page structs are removed. `RootView` is a pinned header + one `ScrollView` with `AccessibilityPermissionCard` (if untrusted) and a two-column layout: left `SpacingSection` + `AboutSection`, right `HideSection`. `SpacingPage.swift → SpacingSection.swift`, `HidePage.swift → HideSection.swift`, `AboutPage.swift → AboutSection.swift`.
- **Compact permission card:** steps are collapsed behind `查看授权步骤`; `重新检查` expands them; `为什么需要辅助功能？` remains a separate disclosure. **Compact About card** replaces the old About page; **Hide tiles** were tightened (30→28 icon, 32–36→32 toggle, 10→8 padding, 9.5/10→9.2 detail font, `minimumScaleFactor` 0.78–0.85) to keep labels readable.
- `Resources/Info.plist` bumped to **1.4.1 / build 11**; `./Scripts/build.sh` succeeds; `codesign --verify --deep --strict` OK; installed to `/Applications/MenuBar Studio.app`; app reports **1.4.1 / build 11 / minos 14.0**.
- `Scripts/check_localization.py` → **256 keys × 5 tables OK**; en/ko/ru zero Han/CJK punctuation. `Scripts/check_compatibility.swift` → **All 59 checks passed**. Remaining `padding` references are the legacy-cleanup key/comment only; remaining `NSStatusItemSelectionPadding` references are legacy cleanup + historical docs/CHANGELOG.
- **Launch migration (macOS 27.3):** `defaults -currentHost read -globalDomain NSStatusItemSelectionPadding` → key missing; `defaults read com.zta.MenuBarStudio initialPadding` → key missing; `NSStatusItemSpacing` remains `0`; process runs from `/Applications/MenuBar Studio.app`.

### Packaging & release (1.4.1)

- **Artifacts:** `dist/MenuBar-Studio-1.4.1.dmg` (2.9 MB class; volume `MenuBar Studio 1.4.1`, contains `MenuBar Studio.app`, `Applications` symlink and the 1.4.1 `安装说明.txt`), `dist/MenuBar-Studio-1.4.1.zip`, `dist/SHA256SUMS.txt`. 1.4.0 DMG/zip + install notes were moved to `dist/archive/` with checksums.
- **SHA-256:** DMG `cccbfc56a1ffcc85d7046c3640f26b792c09e101befb4224fac80a9ddac912ee`; zip `e07ee07edc813e0a47b34f77839f6eb61e05151f78b5617f5db4e8a3ad05e792`. `shasum -a 256 -c SHA256SUMS.txt` → both OK; `hdiutil verify` → VALID.
- **DMG check:** mounted read-only; `MenuBar Studio.app` reports **1.4.1 / build 11**, `codesign --verify --deep --strict` OK; DMG app identical to `dist/MenuBar Studio.app` (`diff -rq`); install notes header `1.4.1（build 11）`.
- **ZIP check:** extracted; app reports **1.4.1 / build 11**, codesign OK; identical to dist app.
- **Git & GitHub Release:** release commit `f883015` on `main`, annotated tag `v1.4.1`; Release <https://github.com/ZTA-misaki/MenuBarStudio/releases/tag/v1.4.1> — title `MenuBar Studio 1.4.1 — 单页仪表盘`, non-draft, non-prerelease, marked **Latest** (1.4.0 now not latest). Assets: `MenuBar-Studio-1.4.1.dmg` (2,944,102 B), `MenuBar-Studio-1.4.1.zip` (2,831,010 B), `SHA256SUMS.txt` (182 B).
- **Published-asset check:** downloaded all three assets from the GitHub Release into a clean directory with `gh release download v1.4.1`; `shasum -a 256 -c SHA256SUMS.txt` → both OK; public download URLs return HEAD 200 with matching Content-Length.
- **Pages/README check:** <https://zta-misaki.github.io/MenuBarStudio/> shows `v1.4.1`, the 1.4.1 download links, the new dashboard screenshots and the 1.4.1 version row; raw `README.md` on `main` shows `v1.4.1`; release links resolve.
- **Auth retained:** `gh` 2.108.0 is installed at `~/.local/bin/gh`; its login is stored in the macOS keyring (`ZTA-misaki`, scopes `repo`, `read:org`, `gist`) and git's credential helper points at that binary, so future `git push` / `gh release` do not need another browser approval.

### Live UI verification (macOS 27.3, unlocked, new build)

- **Single page / no preview:** header shows brand + `全部可见` pill + language switcher + `退出应用`; permission banner is one compact row; left column has 图标间距 + 关于/状态; right column has 隐藏图标 (系统图标 9, 更多系统组件 4, 应用 list + 添加其他应用…). No sidebar, no `nav-spacing/hide/about` tabs, no `MenuBarPreview`/预览 strip, no `选中边距` text anywhere in the AX tree.
- **Spacing 0 → 12 → 0:** real drag sets value/AX `图标间距滑块，当前 12 点`; preview row is absent; real menu bar adopts the spacing and status reads `已应用到 5 个应用 · 用时 1.4 秒`; About `当前间距` shows `12 pt`; `恢复初始值` returns to 0 pt and disables itself.
- **Hide / restore:** clicking 电池 → state `已隐藏` on the tile, **three** counters read `已隐藏 1 项` (header pill, hide-section pill, About card), `全部显示` appears and restores `全部可见`; screenshots `dashboard-hidden.jpg`.
- **Permission card:** `查看授权步骤` expands the 3 macOS-27.3 steps + auto-match line + fallback hint; `收起授权步骤` collapses it; `重新检查` shows `尚未检测到授权（… 检查）· 请按上方步骤操作。` and auto-expands the steps; `为什么需要辅助功能？` disclosure exists; no click interception over the permission card.
- **Language:** switching to English shows `Icon Spacing`, `Hide Icons`, `Turn on Accessibility to identify menu bar apps`, `Show permission steps`, `Reset to the spacing when you first opened the app (0 pt)`, `All visible`; the spacing subtitle reads `Drag the slider to adjust third-party icon spacing.`; all English tile names/details fit at a 1165 pt window. Switching back to 简体中文 works. (At the 960 pt minimum, Chinese labels were verified untruncated; English at 960 was not exhaustively checked.)
- **Add-app picker:** `添加其他应用…` opens the dimmed 500×470 sheet over the whole dashboard; close button dismisses it; the underlying page stays at its scroll position.
- **About/GitHub:** compact About card shows `MenuBar Studio · 版本 1.4.1`, `只读辅助功能 · 无网络、无遥测、无账号 · 开源 MIT`, `系统版本 / 辅助功能 / 当前间距 / 隐藏状态`; GitHub link (`AXLink`, URL `https://github.com/ZTA-misaki/MenuBarStudio`) is present. Link destination not opened in this pass (external browser).
- **Scrolling:** the single `AXScrollArea` scrolls via AX actions: `AXScrollToVisible` on the add-app tile brings the app list into view; `AXScrollToTop` / `AXScrollToBottom` (grid groups) and `AXScrollUpByPage` jump between top and bottom. At the bottom the hide footer note is visible in full (`隐藏通过 macOS 27…` + `隐藏期间…`). CUA's window-scroll injection did not move this SwiftUI scroll view, so a physical wheel/trackpad scroll was not separately recorded — the scroll view itself is confirmed working.
- **Screenshots refreshed on 1.4.1:** `docs/screenshots/dashboard.jpg` (top, 0 pt, all visible), `dashboard-hidden.jpg` (battery hidden, three `已隐藏 1 项` counters), `dashboard-lower.jpg` (apps + About), `permission-steps.jpg` (steps expanded, full card visible). Old page captures retained as historical.
- **1.4.1 post-bump smoke:** after rebuilding/reinstalling 1.4.1, the header and About card show `1.4.1`; 0 pt / `全部可见` on launch; battery hide → three `已隐藏 1 项` counters, then `全部显示` restores `全部可见`; permission steps expand/collapse; screenshots retaken.
- **Not re-tested in this pass:** granted-Accessibility UI (permission card hidden), macOS 14–26 legacy/unavailable layouts in the new single-page layout (the old compatibility cards were carried into `HideSection`), Japanese/Korean/Russian layouts, and a physical trackpad wheel scroll.

## v1.4.0 verification

### Build, routing and package

- `./Scripts/build.sh` succeeds with target **`arm64-apple-macos14.0`** and `-mmacosx-version-min=14.0`; `otool -l` reports `minos 14.0` / SDK 27.3; `codesign --verify --deep --strict` passes.
- `xcrun swiftc -parse-as-library Sources/Models/SystemCompatibility.swift Scripts/check_compatibility.swift -o /tmp/check_compat && /tmp/check_compat` → **All 59 compatibility checks passed**: 14.0/15.7/26.6 → Accessibility + prompt, no native hiding; 27.0/27.2 → Device Control and Data Access + prompt; 27.3/27.4/28.0 → override, no prompt; hiding support; fallback eligibility (14–26 and 28+ yes, 27.x no); version strings; parser rejection; env/argument/defaults override precedence and real-OS fallback.
- DMG: `MenuBar-Studio-1.4.0.dmg` (mounts; volume contains `MenuBar Studio.app`, Applications symlink, `安装说明.txt`); app reports **1.4.0 / build 10 / minos 14.0** and valid ad-hoc signature. `SHA256SUMS.txt` verified for DMG and zip. DMG SHA-256: `9dad8309eb01a82c634d3976462d2c4b776142053ac126dd43bf63ef156c75f8`; zip: `1e8591276a5299527128be6a13bd42744d8d923b9fae558a7a644f2253ca4ab2`.
- `python3 Scripts/check_localization.py` → **259 keys × 5 tables OK** (40 new keys; en/ko/ru zero Han/CJK punctuation; ja no listed Chinese labels).

### Three permission routes, live via overrides (on 27.3)

| Override | Card header / auto-match | Steps / pane | Notes |
| --- | --- | --- | --- |
| none (**27.3**) | `macOS 27.3 起需手动授权…` · `已按 macOS 27.3 自动匹配授权指引。` | 3 steps → 系统与 App 保护覆盖 → `+` → 覆盖系统保护 | Fallback hint shown; About has no compatibility banner; `隐藏接口 = 可用`. English About verified (`Built for macOS 27 · works on macOS 14 and later…`). |
| **27.2** | `macOS 27 需在「设备控制与数据访问」中授权…` · `已按 macOS 27.2 自动匹配授权指引。` | 3 steps → 隐私与安全性 → 设备控制与数据访问 → toggle / `+`; step 1 mentions prompt + 打开系统设置 | Hide page uses native per-item toggles (native framework present); no compatibility banner. |
| **26.6** | `在「辅助功能」中授权…` · `已按 macOS 26.6 自动匹配授权指引。` | 3 steps → 隐私与安全性 → 辅助功能 → toggle / `+`; prompt step; quit/reopen fallback | `兼容模式` sidebar; About compatibility banner, `隐藏接口 = 分隔条（实验性）`, `隐藏状态 = 分隔条隐藏中`; Hide page uses the legacy card, **no** macOS 27 footer; Spacing footnote switches to the macOS 14–26 wording. |

- **Card content checked via AX tree:** header, auto-match line, three steps, fallback hint, and controls all present for each route. **The 打开授权设置… button was not pressed under the 26.6/27.2 overrides on 27.3** — doing so would call the real 27.3 prompt path and could block; the prompt call itself is therefore covered by routing tests, not a live old-system run.
- **Trust auto-detection:** the existing 1.5 s `AXIsProcessTrusted` poll and 1.2 s `settingsOpened` guard are unchanged; the 27.3 path was carried forward from 1.3.0. A live grant/revoke pass is still pending (see gaps).

### Native hiding (27.3, 1.4.0)

- On the real 27.3 mode, toggling **蓝牙** (`hide-system-1`, AXPress) showed `已隐藏 1 项`, `隐藏生效中`, sidebar reveal button, and the tile `已隐藏`; **全部恢复显示** restored `全部图标可见` / `所有图标都在菜单栏上`. `hidingBackend` is native (`visibilityAvailable = compatibility.supportsHiding && MBSVisibilityIsAvailable()`).
- No legacy divider was present in the AX tree after a normal launch.

### Experimental separator hide (26.6 override)

- Hide page renders `兼容模式`, `隐藏图标需要 macOS 27`, and `分隔条隐藏（实验性）` with the section-hide instructions; per-item toggles are replaced.
- Pressing **隐藏左侧图标** (AXPress) set `隐藏生效中` in the sidebar, changed the button to **恢复左侧图标**, showed `生效中：分隔条左侧的图标已移出屏幕…`, and exposed a menu-extra in the app's AX tree: **`AXMenuBarItem description="隐藏分隔条" bounds=[-1.0, 1003.5, 1714.0, 24.0]`** — width 1714 pt = widest screen (1514) + 200, i.e. the bounded expanded length. On macOS 27 expanded-length hiding no longer pushes icons off-screen, so this confirms **item creation, expansion, state, and restore**, not the old-OS visual effect.
- Pressing **恢复左侧图标** collapses it to the visible square (`隐藏生效中` → `全部图标可见`); `legacyDividerHidden` was persisted/reset correctly. After deleting `qaOSOverride` and relaunching on 27.3, the legacy flag was cleared and no `隐藏分隔条` menu extra remained.
- **Not yet verified on real macOS 14–26:** the visual push-off effect, ⌘-drag repositioning/autosave across launches, Live Activities/ultrawide caveats, and real mouse clicks on the toggle (it was exercised with AXPress; the button has no decorative overlay).

### Carried-forward results (1.3.0 / 1.2.x; unchanged code paths)

- **Scroll (1.3.0, temporary probe removed before release):** Icon Spacing fixed 1199 frames / 10 s, mean 8.34 ms, p95 8.83 ms, 0 frames >20 ms; Hide Icons 1200 / 8.33 ms; pre-fix 393 / 25.47 ms. See 1.3.0 notes in CHANGELOG.
- **Compact permission card / real mouse clicks (1.3.0):** real system clicks on 重新检查 and 打开授权设置… worked on the Spacing page; the 27.3 pane opened (~137 ms to settings process; title confirmed ~2.6 s). 1.4.0 changed card text/added lines but kept the button wiring and `.allowsHitTesting(false)` on the preview; real-mouse re-check was **not** repeated in this pass.
- **Five languages (1.3.x):** live switches through all five on the card and old label checks passed; 1.4.0 added 40 keys and passed the strict checker; live English About page and Chinese legacy UI were inspected. The full page × language matrix was not re-inspected.

## Known gaps

- **Real macOS 14–26 devices/VMs are untested.** This is the main gap: prompts, TCC list membership, spacing adoption, real divider hiding and old-window layout need a device pass on at least macOS 14 (or 13/15/26) and 27.0–27.2. Report the exact build.
- **Live Accessibility inventory and grant/revoke** remain unverified (permission never granted on the build machine); the three flows' prompt/registration behaviour on old systems was not observed live.
- **Real mouse clicks** on the 1.4.0 card and the legacy toggle were not repeated with system input (AXPress / AX tree only); the 1.3.0 click evidence predates the new card lines.
- **Legacy separator hide is experimental and section-based:** macOS 27 intentionally does not offer it; Live Activities, ultrawide displays and future macOS changes may affect it. The 4000 pt cap is a safety bound, not a guarantee.
- **Future macOS updates** are handled by runtime probing and the renamed-pane hint, but cannot be guaranteed: private `MenuBarClientCore` selectors, `AXExtrasMenuBar`, or host spacing preferences may change and require an app update. The app degrades without crashing and never requires a reinstall just to run after an OS update.
- **Translations** are not native-speaker reviewed; new legacy terms (Device Control and Data Access, pane prompts) were translated from Apple's localized news/UI terminology and should be confirmed on real localized systems.
- **One machine, one OS build, one chip:** scroll/apply timings and version-override observations are evidence, not cross-OS benchmarks.

**What would strengthen the evidence:** a real-device pass on macOS 14 and 26 + 27.2, a live Accessibility grant/revoke, a real-mouse click on the new card/toggle, and an automated UI harness.
