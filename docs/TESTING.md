# Testing and verification

MenuBar Studio has no CI. This page records the latest verification (v1.4.0), the evidence behind it, and what remains unverified. Release-by-release history lives in [CHANGELOG.md](../CHANGELOG.md).

All live tests ran on one Apple Silicon Mac, **macOS 27.3 (26C62)**, system language zh-Hans, in **fallback mode**: Accessibility was never granted. macOS 14–26 behaviour was exercised by **version override on this same 27.3 Mac** (see below), not on real older systems.

## Environment

- App **1.4.0 (build 10)**, ad-hoc signed, run from `/Applications`; `LC_BUILD_VERSION minos 14.0`, SDK 27.3.
- ~14 visible menu bar items; no Accessibility grant at any point; `AXExtrasMenuBar` inventory remains unverified live.
- **Version override (QA only):** `defaults write com.zta.MenuBarStudio qaOSOverride -string 26.6` (or `27.2`) and relaunch; cleared with `defaults delete … qaOSOverride`. A 26.6 override on 27.3 also forces the native visibility backend off (it is only available on 27+), so the legacy path can be exercised. No override is set in a released/default state.
- Screenshots refreshed from 1.4.0 on 27.3: `docs/screenshots/spacing.jpg`, `about.jpg`, `hide-permission.jpg`. `permission-card-languages.png` / `languages.png` are carried over from 1.3.x (the 27.3 card text they show remains applicable; they predate the auto-match line).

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
