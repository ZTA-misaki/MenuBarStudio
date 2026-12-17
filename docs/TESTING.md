# Testing and verification

MenuBar Studio has no automated test suite and no CI. This document records how versions 1.1.0, 1.1.1, 1.2.0, 1.2.1 and 1.2.2 were verified, separates what was exercised live from what was exercised with a simulated inventory, and lists what is still unverified. It is meant to be honest enough to be useful: please read [Known gaps](#12-known-gaps-and-what-is-not-claimed) before treating any result as universal.

## 1. Scope, environment and evidence levels

**Environment**

- One Apple Silicon Mac running **macOS 27.3** (build 26C62), system language Simplified Chinese.
- App version **1.2.2** (build 7), ad-hoc signed, run from `/Applications`. The spacing, probe, hide/reveal and simulated-inventory evidence in sections 2–5 and 7 was collected on **1.1.0 (build 3)**; the permission-card checks in section 6.1 are from **1.1.1 (build 4)**; the prompt-API and first localisation checks in section 10 are from **1.2.0 (build 5)**; the permission-guide localisation re-check in section 10.4 is from **1.2.2 (build 7)**; the real-mouse click checks in section 11 are from **1.2.1 (build 6)**.
- About **14 visible menu bar items**, including Stats (several icons), State (2 icons), Clash, and Apple's system items. Three third-party apps owned menu bar items on the test machine and were the participants for the spacing sweep.
- **Accessibility was not granted** to MenuBar Studio on the build machine during any verification pass (on macOS 27.3, granting requires adding the app under 系统与 App 保护覆盖 with **+ → 覆盖系统保护**, the Mac password and five confirmation dialogs, none of which was performed; `tccutil reset Accessibility com.zta.MenuBarStudio` was tried during the earlier diagnosis and did not help). All live tests therefore ran in **fallback mode**. The live `AXExtrasMenuBar` inventory path was verified only with a simulated snapshot — see [section 6](#6-accessibility-inventory-path-what-is-and-is-not-verified) and [section 7](#7-simulated-inventory-test-only-build).
- **1.2.0 localisation checks** ran on the same machine (`zh-Hans` system language); the UI was switched through all five languages. Results are in [section 10](#10-localization-and-permission-click-timing-v120-live). The layout is unchanged in 1.2.1 and 1.2.2; the translation tables were revised in 1.2.2.
- **1.2.1 real-mouse checks** ran on the same machine with the Spacing window active and key; a real system click at the button centre was used (not only `AXPress`). Results are in [section 11](#11-real-mouse-click-interception-v121-live).
- **1.2.2 localisation re-check** ran on the same machine (`zh-Hans` system language): switched through all five languages, inspected the rendered permission card's accessibility text, and captured the four-language montage. Results are in [section 10.4](#104-permission-guide-localisation-re-check-v122-live). Permission stayed ungranted (fallback mode).
- **Final-build timing check:** after a 300 ms respawn grace for apps in `/Applications` was added, the final 1.1.0 build applied spacing to **4 participating apps in about 1.5 s** (still fallback mode).

**Evidence levels used below**

| Level | Meaning |
| --- | --- |
| **Live** | Exercised on the real app and macOS 27.3 through the app's UI, host preferences and real menu bar; observed or measured. |
| **Live (probe)** | Exercised with a small purpose-built test app that was removed afterwards. |
| **Simulated** | Logic exercised in a temporary test-only build of MenuBar Studio with a fixed inventory snapshot. Not shipped; deleted. |
| **Not exercised** | Code-reviewed only; needs Accessibility granted or another Mac. |

**Test matrix**

| Area | Method | Result |
| --- | --- | --- |
| Spacing 0 → 16 through the real UI | Live | 17/17 applied, ~1.1 s each on the pre-grace sweep build, no failures; every step produced a distinct layout; `≪` from 7 pt with that icon count |
| Final-build spacing timing | Live | 4 participating apps, ~1.5 s, including the 300 ms in-Applications respawn grace |
| Negative-spacing probe (fixed-width vs variable-length items) | Live (probe) | Fixed-width responds linearly; variable-length clamps at 0; explains the 0–16 range |
| Spacing restart of 3 owners | Live | All restarted in parallel; one restart per app; no failures |
| Multi-icon app semantics | Live (probe: Aurora Probe) | One app listed; one restart; all 3 icons survive; hiding removes all 3 |
| Hide system items and combinations | Live | Icons disappear and restore; counts update |
| Hide a multi-icon app (Stats) | Live | All its icons disappear together; restoring brings both back |
| Hidden state across spacing restarts | Live (probe: Aurora Probe) | The hidden app is restarted and stays hidden |
| Manual add via picker | Live | Added and hidden; search works; others unaffected |
| Quit while hiding / relaunch | Live | Everything restored on quit; saved hidden set re-applied on relaunch |
| Fallback discovery | Live | Generic heuristic list; a non-owner (Mos) can appear |
| Inventory counts and summary | Simulated | Per-app counts, `×N` chips and `已识别 N 个应用 · M 个菜单栏图标` correct |
| Non-owner excluded from spacing | Simulated | Mos not among spacing participants |
| Outside-Applications blocker | Simulated | Hiding paused, amber UI, all icons visible, reasons listed |
| Hiding an outside app itself clears its blocker | Simulated | Hiding then proceeds |
| Unnameable-item blocker | Simulated | Hiding paused; explanatory message |
| Permission card flow (打开授权设置…, 重新检查, activation feedback) — 1.1.1 | Live (UI automation + logs) | Pane opens at 系统与 App 保护覆盖; timestamped feedback; refreshed on activation; old prompt suppressed; app absent from the permission list |
| Permission primary button — 1.2.0 (AXPress) | Live (Accessibility action + logs) | Prompt API removed; pane opens at 系统与 App 保护覆盖 in ~1.7 s via `AXPress`; real mouse clicks on the Spacing page were still intercepted (fixed in 1.2.1) |
| Real mouse clicks on Spacing permission card — 1.2.1 | Live (real system clicks + event logs) | 重新检查 → timestamped feedback; 打开授权设置… → settings process in ~0.2 s; pane title `系统与App保护覆盖` once loaded (~1.5–2.6 s); `已打开…` note kept; Hide page unaffected |
| Inactive-window first click (`FirstClickWindow`) | **Not automated** | Code-reviewed only; real clicks tested on an active/key window |
| Language switching (top-right pills) | Live | zh → en → ja → ko → ru → en; window, sidebar, all three pages, system items, preview strip, permission card/feedback localised; switcher visible on all pages; no language entry in sidebar/page/menu |
| Dynamic feedback across language switch | Live | 重新检查 feedback produced in Russian re-rendered in English (same check time) |
| Language persistence and default | Live | `appLanguage=en` survived relaunch; fresh defaults → Chinese on the zh test Mac |
| Translation tables | `Scripts/check_localization.py` | 5 tables × 210 keys; identical key sets; placeholders match; no empty values; no stray `%`; **since 1.2.2**: en/ko/ru zero Han characters & zero CJK punctuation, ja no Chinese labels/notes |
| Permission-guide localisation — 1.2.2 | Live (all five languages; rendered AX text + screenshots) | en/ko/ru: 0 Han / 0 CJK punctuation; ja: official Japanese labels, no Chinese; zh-Hans keeps Chinese labels; About paragraph target-language |
| Every page × every language visually reviewed | **Not done** | Representative pages and the five-language montage checked; not exhaustive |
| Actual Accessibility grant and live `AXExtrasMenuBar` enumeration | **Not exercised** | Granting requires the Mac password + five warnings; permission remained ungranted |
| Grant / revoke transitions without restart | **Not exercised** | Requires an actual grant; reviewed in code and checklist |
| Parity across Macs / OS builds / chips | **Not claimed** | One machine, one OS version, Apple Silicon only |

The spacing sweep, Aurora Probe and simulated-inventory work are from the 1.1.0 pass; the negative-spacing dot probe is from the 1.0.x investigation. The 1.1.1 pass adds the permission-flow checks in [section 6.1](#61-permission-flow-and-button-feedback-v111-live); the 1.2.0 pass adds the prompt-API and localisation checks in [section 10](#10-localization-and-permission-click-timing-v120-live) (its click checks used the Accessibility action/window-directed automation and missed the hit-testing bug); the 1.2.1 pass adds the real-mouse click checks in [section 11](#11-real-mouse-click-interception-v121-live); the 1.2.2 pass adds the stricter checker and the permission-guide localisation re-check in [section 10.4](#104-permission-guide-localisation-re-check-v122-live). The 0→16 sweep ran on a build before the final respawn grace was added; the 4-app timing check was run on the final 1.1.0 build. The hide/reveal cases in [section 5](#5-live-hide-reveal-and-restart-behaviour) combine records from the 1.0.x passes with the 1.1.0 fallback-mode pass; hiding internals are unchanged in 1.1.0 apart from the blocker gate described in [ARCHITECTURE.md](ARCHITECTURE.md#7-visibility).

## 2. Negative spacing investigation

Version 1.0.0 offered −8…+16 pt. A user-visible symptom was that −8 and 0 looked identical in the real menu bar even though the preference was written and the apps restarted.

A probe app with five colored-dot `NSStatusItem`s was created two ways; dot center distances were measured from screenshots:

| Status item kind | −8 pt | 0 pt | +4 pt |
| --- | --- | --- | --- |
| `NSStatusItem.squareLength` + image only (fixed width) | 28 px | 44 px | 52 px |
| `NSStatusItem.variableLength` + text (what real menu bar apps use) | **92 px** | **92 px** | 100 px |

- Fixed-width image-only items responded linearly from −20 to +32 pt. Center distance was `22 pt + setting`, i.e. 2 px per point on the Retina capture.
- Variable-length items clamped the effective spacing at 0: −8 and 0 were pixel-identical; only positive values changed the layout.

**Conclusion:** negative `NSStatusItemSpacing` values are accepted by macOS but have no effect on the variable-length status items that real apps use. They were not a write or restart failure.

**Change in 1.0.1** (still in 1.2.0): the spacing slider range is 0–16 pt; the selection-padding slider is 0–16 pt; stored out-of-range host values and initial values are clamped/rewritten at launch (`AppModel.start()`). The measurements above come from the 1.0.x investigation.

## 3. Spacing 0 → 16 sweep (live)

**Procedure.** Starting at 0, the app's own slider was moved one point at a time to 16, going through the real UI (slider → debounce/release → write host preferences → restart participating apps → menu bar re-renders). Each step waited for the app to report the apply result, then the menu bar was captured at 3024 px wide. The left edge x of the same fixed text label (`RAM`) was measured in each screenshot; the label's width is constant, so a change in x directly reflects a layout change.

**Apply result.** Every one of the 17 steps applied to the 3 third-party owners in about **1.1 s**, with no failures. `NSStatusItemSpacing` held the expected value 0…16 at each step. **Final-build timing:** the sweep ran on a build before the final 300 ms in-Applications respawn grace was added; after the grace was added, a spot check on the final 1.1.0 build applied spacing to **4 participating apps in about 1.5 s**. The grace changes relaunch timing, not the spacing values being tested; the sweep was not re-run on the final build.

| Spacing (pt) | 0 | 1 | 2 | 3 | 4 | 5 | 6 | 7 | 8 | 9 | 10 | 11 | 12 | 13 | 14 | 15 | 16 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `RAM` x (px) | 1946 | 1938 | 1932 | 1924 | 1919 | 1911 | 1904 | 1895 | 1890 | 1882 | 1873 | 1867 | 1860 | 1854 | 1848 | 1841 | 1833 |

- The x coordinate decreases strictly at every step: **every position from 0 to 16 produced a distinct real layout**, not just a different preference value.
- **0–6 pt:** all icons visible.
- **7 pt and above:** a `≪` overflow indicator appeared and macOS began folding icons from the left. The layout still changed at every step (x kept decreasing).
- A 0 / 3 / 6 pt comparison and a 6 / 7 / 16 pt overflow comparison are in `docs/screenshots/menubar-spacing-compare.png` and `menubar-overflow.png`.

**Scope.** These are measurements from one machine with about 14 icons. They demonstrate that the full 0–16 range is effective and that the overflow threshold is not a constant. Do not read the 7 pt threshold as universal: it depends on how many icons you have, their widths and the display layout. Treat 0–16 as "all steps are real", not "0–16 always fits".

## 4. Synthetic Aurora Probe.app (live, fallback mode)

To verify multi-icon-per-app semantics without depending on any particular third-party app, a small synthetic test app was built:

- `LSUIElement` app placed in `/Applications` (it was **not** part of the repo and was removed afterwards).
- It creates 3 `NSStatusItem`s, so it is one app with three menu bar icons.

Observed in fallback mode (no Accessibility):

- The fallback heuristic listed it as **one** app, not three.
- Changing the spacing restarted it once: its PID changed while **all 3 items were still present**.
- Hiding it (together with Stats) removed all 3 of its icons.
- Its hidden state survived subsequent spacing restarts (the app was restarted while hidden and stayed hidden).

This confirms the per-bundle model used by the inventory candidates: one app = one candidate = one restart, regardless of icon count.

## 5. Live hide, reveal and restart behaviour

The 1.1.0 pass ran without Accessibility, i.e. in fallback mode with the app in `/Applications`. The specific system-item, picker and Stats observations below were recorded during the 1.0.x passes; the Aurora Probe cases are from the 1.1.0 pass. The 1.1.0 hide internals are the same allow-list code with the blocker gate added, and hiding/reveal/quit/relaunch were exercised live again in the 1.1.0 fallback-mode pass.

| Case | Action | Observed |
| --- | --- | --- |
| Hide a system item | Toggle Wi‑Fi off | Wi‑Fi icon disappears from the real menu bar; the other icons and MenuBar Studio's own icon stay; toggling it back restores it |
| Combined hiding | Hide Battery, Clock, input menu and State together | All four entries disappear; the count shows `已隐藏 4 项`; `全部显示` restores everything |
| Hide a multi-icon app | Hide Stats | Stats' sensor block and network block disappear together (per-app hiding); restoring brings both back |
| Manual add | `添加其他应用…` → search → `添加并隐藏` | The chosen app is added and hidden; search works; other apps are not affected |
| Quit while hiding | Quit the app with hidden items | Every icon and system behaviour is restored; no restriction survives the process |
| Relaunch | Open the app again | The saved hidden set is re-applied about 0.65 s after launch |
| Persistence | Change spacing and hidden items, quit, reopen | Both are remembered; spacing persists in the host preferences |
| Menu bar icon | Left-click the status item | Shows / hides the main window; verified in both directions |
| Own icon while hiding | Hide items with the app in `/Applications` | MenuBar Studio's own menu bar icon remains visible |
| Restore initial values | 16 pt → `恢复初始值` | Returns to the baseline (0 / 0 on the test machine); 3 apps restarted; `已应用到 3 个应用` |
| Selection padding | Drag the second slider 0 → 4 pt (earlier 1.0.x pass) | `NSStatusItemSelectionPadding = 4` is written; the layout changes; live preview works |
| Spacing reset | Set spacing back to 0 / 0 before finishing | Baseline restored; all icons visible |

## 6. Accessibility inventory path: what is and is not verified

**Why this matters.** In 1.2.0, live menu bar discovery depends on the user granting Accessibility. On the build machine the permission was never granted, so the real `AXExtrasMenuBar` scan was never run against real apps. The aggregation, candidate and safety logic was instead exercised with a simulated snapshot ([section 7](#7-simulated-inventory-test-only-build)). 1.1.1 changed only the permission-flow UI/feedback; 1.2.0 changes the primary-button click path and adds localisation. [Section 6.1](#61-permission-flow-and-button-feedback-v111-live) covers the 1.1.1 permission-card checks and [section 10](#10-localization-and-permission-click-timing-v120-live) the 1.2.0 checks.

### 6.1 Permission flow and button feedback (v1.1.1, live)

**What changed and why.** On macOS 27.3, `AXIsProcessTrustedWithOptions(prompt: true)` is suppressed: logs showed `display=forceShow` → `phase=notEntitled` → `phase=recentlyDenied via=bundle`, no alert appeared, and MenuBar Studio was not added to the permission list (the list showed 6 other apps). The list is **System Settings → Privacy & Security → 系统与 App 保护覆盖 / System & App Protection Override**, and it has no per-app switch: the user must add the app with **+**, then choose **覆盖系统保护 / Override System Protections** (not **选择 Apps / Choose Apps**), confirm five warnings, allow the override, enter the Mac password and choose **修改设置**. The 1.1.0 card assumed a switch existed; its `授权辅助功能…` button only called the suppressed prompt, and `重新检查` returned silently when trust was unchanged — both looked dead. 1.1.1 fixed the card copy and feedback, but its primary button still called the prompt API first; the 1.2.0 prompt-API removal is covered in [section 10.2](#102-permission-primary-button-timing-live), and the 1.2.1 real-mouse fix in [section 11](#11-real-mouse-click-interception-v121-live).

**Verified live in 1.1.1** (UI automation + system logs):

- **打开授权设置… (1.1.1)** called `AXIsProcessTrustedWithOptions(prompt: true)` to register the request and then opened `x-apple.systempreferences:…Privacy_Accessibility`; System Settings opened at the pane titled `系统与App保护覆盖`. **1.2.0 removes the prompt call** — the button now only opens the pane directly (see [section 10.2](#102-permission-primary-button-timing-live) and [section 11](#11-real-mouse-click-interception-v121-live)).
- **重新检查** always updates the amber feedback line and never silently returns. With trust unchanged it shows e.g. `尚未检测到授权（04:41:25 检查）。请在「隐私与安全性 → 系统与 App 保护覆盖」中点「+」添加「菜单栏工坊」，并在弹窗中选择「覆盖系统保护」；若误点了「选择 Apps」，请用「−」移除后重新添加。完成后会自动识别，也可再点「重新检查」。`
- **Returning to the app** (activation observer) re-checks trust and refreshes the timestamp in that feedback line.
- **The new card** shows the numbered four-step guide and the two buttons `打开授权设置…` / `重新检查` (the separate `打开系统设置` button is gone); the About page's `权限与隐私` copy mentions the manual add + `覆盖系统保护` flow.
- **Prompt suppression / permission list.** Logs showed the suppressed-prompt phases above; MenuBar Studio was not in the permission list before the manual add, and the old alert was never displayed.
- **`tccutil reset Accessibility com.zta.MenuBarStudio`** was tried during diagnosis; it did not make the old prompt appear or add the app to the list, and the permission remained ungranted. It is documented only as an optional way to clear a stale grant.

**NOT done live:** the actual grant — clicking **+**, choosing the app, **覆盖系统保护**, five warnings, the Mac password, **修改设置** — was not performed in any pass. We did not change permissions, and the permission state remained **ungranted**. Consequently the post-grant transitions (feedback `已检测到授权，正在读取这台 Mac 的菜单栏清单…`, inventory loading, the card disappearing, revoke returning to fallback) and the live AX inventory are **not** live-verified; they follow from the same trust check and were reviewed in code, with inventory state exercised only through the simulated snapshot (section 7).

### 6.2 What was verified (inventory logic)

- The code builds, and the scan is only started when `AXIsProcessTrusted()` is true.
- The inventory is built from the public Accessibility API: `AXUIElementCreateApplication`, `AXExtrasMenuBar`, `kAXChildrenAttribute`, messaging timeouts, an `AXUIElement` type check on the attribute value, and an attribute-name check to tell "no menu bar" from "refuses Accessibility". This is the same API family used by other menu bar managers (Ice, Thaw); that is design context, not test evidence.
- The data model, aggregation and safety rules were exercised with a simulated snapshot: per-app counts, `×N` chips, summary text, exclusion of non-owners, blocker pausing, unnameable blocking, and clearing a blocker by hiding the outside app itself.
- Candidate derivation from a snapshot, spacing participant selection, and allow-list construction were exercised with that snapshot.
- The fallback path (heuristic candidate list, spacing, hiding, blocker for the app's own location) was exercised live.

### 6.3 What was NOT exercised live

- The actual Accessibility grant (see 6.1) and real `AXExtrasMenuBar` values from third-party or system apps; the actual per-app item counts.
- The grant/revoke transitions: the card disappearing on a real grant, the `已检测到授权…` feedback, the inventory loading automatically, and returning to fallback after removing the entry.
- The 0.15 s timeout and 0.5 s retry against busy, hung or refusing apps, and the refused-vs-no-menu-bar distinction on real apps.
- Real unreadable (AX-refused) apps, e.g. Little Snitch; real processes without a bundle ID; real outside-Applications apps.
- Automatic re-scan after launch/terminate, the 450 ms debounce, and pruning of stale entries.
- Restarting only real owners in trusted mode. The restart mechanism itself (`SpacingService`) is shared with fallback mode and was exercised live; only owner *selection* through the inventory was not.
- Any second Mac, macOS 27.0–27.2, Intel, multiple displays or different notch layouts.

### 6.4 How to verify once Accessibility is granted (also a good first-run check for a new release)

1. Put `MenuBar Studio.app` in `/Applications` and launch it. **With real mouse clicks** (not only `AXPress`), press **重新检查** once: a timestamped `尚未检测到授权…` feedback line should appear. Press **打开授权设置…**: on 1.2.1 a real click opens System Settings at **隐私与安全性 → 系统与 App 保护覆盖** in about 0.2 s and the feedback should switch to the "page opened" note. (1.2.0's `AXPress` check was ~1.7 s; its real clicks were intercepted — see [section 11](#11-real-mouse-click-interception-v121-live).) If the MenuBar Studio window is inactive, `FirstClickWindow` should let that first click reach the button (code-reviewed; not automated in this pass) — click again if nothing happened.
2. In that pane click **+** → **菜单栏工坊** (under 最近请求 if present; the app no longer registers a request since 1.2.0, so it may not be listed — use **选择 App…** → 应用程序 → 菜单栏工坊) → **覆盖系统保护** (not **选择 Apps**) → confirm the five warnings → **允许系统与 App 保护覆盖** → enter the Mac password → **修改设置**. Do not choose 选择 Apps; if you do, remove the entry with **−** and add it again.
3. Return to MenuBar Studio. Within ~2 s the amber permission card should disappear (no app restart), the Hide page section caption should show `已识别 N 个应用 · M 个菜单栏图标`, and the About page should show `辅助功能 已授权`.
4. Compare the list with your real menu bar. Multi-icon apps should show `运行中 · k 个图标` and their spacing chips `×k`. Background apps that own no menu bar items should not appear; a running third-party app that is not a menu bar owner should not appear. An app running outside `/Applications` should show an amber `不在 Applications · 运行中 · …` subtitle.
5. **Outside-app blocker:** with at least one hidden item selected, launch a third-party app that owns a menu bar item from outside `/Applications` (for example a copy in `~/Applications` or an agent in `~/Library/Application Support`). After the next scan (a launch/quit event triggers one), hiding should pause with `隐藏暂未生效 · N 项待处理` and a reason listing that app. All icons, including the ones you wanted hidden, must remain visible. Then mark that outside app hidden in its tile: hiding should now proceed. Unhide it: hiding should pause again. Quit it: the app should retry and succeed.
6. **Unnameable items:** have a process without a bundle ID publish a status item (needs a small test helper). Hiding should pause with `发现 N 个无法识别所属应用的菜单栏图标…`. Quit that process: hiding should retry and succeed.
7. **Spacing participants:** the chips should list only real owners. Excluding an owner should leave it running while the others relaunch. An owner with several icons should be restarted once. A non-owner app should not be relaunched. For an app that launchd or its parent respawns, check that it is detected within the grace period (300 ms in `/Applications`, 1.4 s outside) and not launched a second time; otherwise check that it is relaunched with `open -g -a` and that only one instance is running afterwards.
8. **Revoke at runtime:** remove the MenuBar Studio entry with **−** in **系统与 App 保护覆盖** (macOS 27.3 has no per-app switch). Within ~2 s the card and `辅助功能 未授权` state should return, the feedback should read `授权已失效；已回到推测模式。…`, the summary and counts should disappear, and candidates should fall back to the heuristic list. Hiding should continue to work (with only the own-location blocker). Re-grant: **+** → 菜单栏工坊 → **覆盖系统保护**; the inventory should come back without restarting the app.
9. **Launch/quit refresh:** with the app running and trusted, launch a menu bar app that was not there before; within about a second it should appear in the candidate list. Quit it: the list should update again.

If any step fails, please file an issue with the step number, your macOS build, chip, icon count, permission state and relevant screenshots (see [CONTRIBUTING.md](../CONTRIBUTING.md#bug-reports)).

## 7. Simulated inventory (test-only build)

Because Accessibility could not be granted on the build machine, a **temporary test-only build** replaced the scanner output with a fixed `MenuBarInventorySnapshot` to drive the real `AppModel`, candidate list, spacing selection and blocker logic. The mock was never merged and has been deleted; **no mock code ships**.

Snapshot used:

- Stats = 7 items, State = 2 items, Clash = 1 item (all in `/Applications`).
- A simulated "iStat Menus Status" with 3 items, running outside `/Applications`.
- Optionally one unnameable item (a process without a bundle ID).
- Mos running as a non-owner app with no menu bar items.

Verified with this build:

- Hide tiles show counts (`运行中 · 7 个图标`, …) and the section summary shows `已识别 N 个应用 · M 个菜单栏图标`; spacing chips show per-app counts such as `×7` and `×2`.
- A non-owner (Mos) is excluded from spacing participants; applying spacing targets 3 owners.
- Selecting a hidden item while the outside app is visible pauses hiding: the amber `隐藏暂未生效` state and the reasons are shown, and all icons remain visible.
- Marking the outside app itself hidden clears that blocker and lets hiding proceed; the outside app is allowed when deliberately hidden.
- An unnameable item produces the "无法识别所属应用" blocker message and pauses hiding.
- Clearing the blocker state (for example marking the outside app hidden) lets the next apply proceed.

**What this proves and does not prove.** It proves the aggregation, count display, selection and blocker logic work against a snapshot shaped like the real data model. It does **not** prove that the real AX scan produces the expected snapshot; that requires the steps in [section 6](#6-accessibility-inventory-path-what-is-and-is-not-verified).

## 8. Repeatable manual checklist

For maintainers and contributors. Adjust paths and names to your setup; do not include personal or machine-identifying data in issues.

**Setup**

```bash
# Environment check
sw_vers
uname -m
# Build and install to /Applications
./Scripts/build.sh
./Scripts/install.sh
# Read the current host spacing keys
defaults -currentHost read -globalDomain | grep -E 'NSStatusItem(Spacing|SelectionPadding)'
# Read app settings
defaults read com.zta.MenuBarStudio
```

Use a Mac you can restore. Quit apps with unsaved work before spacing restarts; grant or revoke Accessibility only when you intend to. On macOS 27.3, granting means adding the app under **系统与 App 保护覆盖** with the **+ → 覆盖系统保护** flow (it requires the Mac password and five warnings). After each rebuild, check whether the grant still applies — ad-hoc signatures can make macOS treat a rebuilt app as new; if the card returns, remove a stale entry with **−** and add the new build again with **+** and **覆盖系统保护**.

**A. Fallback mode (Accessibility off)**

- [ ] Launch from `/Applications`. Both the spacing and hide pages show the amber permission card; About shows `辅助功能 未授权`; the inventory summary is absent.
- [ ] The card shows the macOS 27.3 note, the four numbered steps and the two buttons `打开授权设置…` / `重新检查` (no separate `打开系统设置` button). The About page `权限与隐私` row mentions adding the app manually and choosing `覆盖系统保护`.
- [ ] Press **重新检查** with a **real mouse click** at the button centre: an amber feedback line with the current `HH:mm:ss` appears (`尚未检测到授权（… 检查）…`). Press it again: the timestamp updates. Switch to another app and back: the timestamp refreshes when the app becomes active.
- [ ] Press **打开授权设置…** with a **real mouse click**: System Settings opens on the `系统与 App 保护覆盖` pane (settings process in ~0.2 s; pane title confirmed once loaded, ~1.5–2.6 s; 1.2.0's `AXPress` check was ~1.7 s) and the card shows the `已打开「系统与 App 保护覆盖」页面…` note. The note should stay visible through the activation notification from that click. If the window was inactive, the first click should be handled by `FirstClickWindow` (not automated in this pass); click again if nothing happened. Do not change permissions for this check.
- [ ] **Real mouse click check (not only AXPress):** on the Spacing page click the centre of both permission-card buttons with the system mouse; both must run their action. `AXPress`/keyboard automation can pass while real clicks fail (the 1.2.0 hit-test bug). Repeat on the Hide page for comparison.
- [ ] Spacing: chips show the heuristic list; set 0 → 3 → 6, capture the menu bar each time and confirm the layout changes; check `NSStatusItemSpacing` written. Set back to 0.
- [ ] Hide one system item; confirm it disappears and toggling restores it. Hide one app and use `全部显示`.
- [ ] Hide something, quit the app, confirm everything returns; relaunch and confirm the hidden set re-applies.
- [ ] Confirm the app's own menu bar icon stays visible while hiding (app in `/Applications`).
- [ ] Move the app outside `/Applications` and try to hide: the own-location blocker (`隐藏暂未生效`) should pause hiding; move it back before continuing.

**B. Trusted mode (Accessibility granted)**

- [ ] Grant Accessibility using the **+ → 覆盖系统保护** flow in [section 6.4](#64-how-to-verify-once-accessibility-is-granted-also-a-good-first-run-check-for-a-new-release); within ~2 s the card disappears, `已识别 N 个应用 · M 个菜单栏图标` appears and About shows `辅助功能 已授权` — without restarting.
- [ ] (Optional, if you are willing to change permissions) Wrong-choice check: add the app with **选择 Apps** instead of **覆盖系统保护**. The card should remain and **重新检查** should still report `尚未检测到授权…`; remove the entry with **−** and add it again with **覆盖系统保护**.
- [ ] Tiles and chips show icon counts; multi-icon apps show `×k`; non-owners are absent; outside apps show the amber subtitle.
- [ ] Outside-app blocker: with hiding active, start an outside-Applications app that owns an item. Hiding pauses with the reason, all icons visible. Mark the outside app hidden → hiding proceeds. Quit it, or move it to `/Applications` and reopen it → retry succeeds.
- [ ] Unnameable-item blocker (needs a test helper): pause + reason; quit the helper → retry succeeds.
- [ ] Spacing: only owners are restarted; excluding one owner leaves it alone; an owner with several icons restarts once; no duplicate process after an outside helper restart.
- [ ] Revoke Accessibility by removing the MenuBar Studio entry with **−** in `系统与 App 保护覆盖` (there is no per-app switch): within ~2 s the card returns, the feedback reads `授权已失效；已回到推测模式。…`, and counts disappear; hiding continues in fallback. Re-grant with **+ → 覆盖系统保护**: the inventory returns without a restart.
- [ ] Launch a new menu bar app while running: it appears in the list within about a second; quit it: the list updates.
- [ ] Prune check: an app that stops publishing items (while still running and readable) disappears from the candidate list after a scan; hidden and pinned apps are kept.

**C. Layouts**

- [ ] Repeat the 0 → 16 sweep, or at least 0 / 6 / 7 / 16, with a different number of visible icons and with/without a notch or external display. Record where `≪` starts; it is expected to move.
- [ ] Confirm `选中边距` changes the layout and is persisted.

**D. Localization (v1.2.0–1.2.2)**

- [ ] The top-right segmented switcher is visible on Spacing, Hide and About: globe + localised `语言设置` label + 简体中文 / English / 日本語 / 한국어 / Русский; the active pill uses the accent gradient. `管理` lists only 图标间距 and 隐藏图标; there is no language entry in the sidebar, no separate language page, and no language item in the app menu or menu bar menu.
- [ ] Switch 简体中文 → English → 日本語 → 한국어 → Русский → English. Window title, sidebar, page text, system-item names/details, preview strip, permission card/feedback and menus/tooltips change immediately, without a restart. The selected page stays selected; the language switcher stays visible on every page.
- [ ] Check the app name per language: 菜单栏工坊 / MenuBar Studio / メニューバー工房 / 메뉴바 스튜디오 / MenuBar Studio; the subtitle line stays `MenuBar Studio`. Japanese fits the sidebar on one line; Russian sidebar labels fit on one line.
- [ ] Permission guide labels: in en/ja/ko/ru every label is in the selected language and uses the real macOS 27.3 system names for that language — **no Chinese labels, notes or parentheses**, and in `en`/`ko`/`ru` no Han characters or CJK punctuation at all; `ja` uses the official Japanese labels. App-owned buttons/text are in the selected language; the About → 权限与隐私 paragraph is fully target-language. (The zh-Hans UI keeps the Chinese labels.) If a non-Chinese card shows a Chinese System Settings label on 1.2.2+, report the language and a screenshot.
- [ ] Dynamic feedback: while untrusted, press **重新检查** in one language (e.g. Русский), then switch to English — the same timestamped feedback re-renders in English with the same check time.
- [ ] Persistence: switch to English, quit, relaunch → still English; `defaults read com.zta.MenuBarStudio appLanguage` shows `en`. With `appLanguage` removed and the app relaunched, the first supported macOS preferred language is used (Simplified Chinese on a zh Mac).
- [ ] Run `python3 Scripts/check_localization.py` → all five tables pass (en/ko/ru: zero Han and zero CJK punctuation; ja: no Chinese labels/notes).
- [ ] Note what was not checked: every page in every language (3 × 5), the non-permission pages after the Korean quote normalisation, and native-speaker review of each translation.

**Recording results.** For spacing comparisons, capture the menu bar strip on the same display and measure a fixed label's x position; for hiding, capture before/after strips. Note macOS version and build, chip, app version/build, Accessibility state (granted/fallback), interface language, how many menu bar items and which multi-icon apps were present. For an issue, include only what is needed and redact anything personal.

## 9. Cleanup and reset

After testing:

```bash
# 1. Quit the app — releases the hiding assertion and restores every icon
pkill -x MenuBarStudio

# 2. Optional: clear app settings and caches
defaults delete com.zta.MenuBarStudio

# 3. Optional: remove the host-level spacing preferences (running apps adopt this on next launch)
defaults -currentHost delete -globalDomain NSStatusItemSpacing
defaults -currentHost delete -globalDomain NSStatusItemSelectionPadding

# 4. Optional: remove the app
rm -rf "/Applications/MenuBar Studio.app"

# 5. Optional: clear a stale Accessibility grant for this bundle (it does not add the app)
tccutil reset Accessibility com.zta.MenuBarStudio
```

Verify:

```bash
defaults -currentHost read -globalDomain | grep -E 'NSStatusItem(Spacing|SelectionPadding)' || echo "host spacing keys removed"
defaults read com.zta.MenuBarStudio 2>&1 | head
```

Notes:

- Deleting the host preferences affects the whole current user on this Mac; running apps only pick up the change when relaunched (or at next login). To restore a particular layout instead, set the sliders back to 0 / 0 (or your baseline) and relaunch the participating apps.
- The test machine was left at **0 / 0** spacing with **all icons visible** and **Accessibility ungranted** (no permission changes were made during the 1.1.1, 1.2.0, 1.2.1 or 1.2.2 passes); `Aurora Probe.app` and the mock build were removed and no test code remains in `Sources/`.
- `tccutil reset Accessibility com.zta.MenuBarStudio` only clears an existing grant; it does not add the app to the macOS 27.3 list. After clearing, use the **+ → 覆盖系统保护** flow.
- Deleting app settings also clears `appLanguage`, so the next launch re-picks the first supported language from macOS preferred languages. To reset only the interface language: `defaults delete com.zta.MenuBarStudio appLanguage` (quit the app first).

## 10. Localization and permission-click timing (v1.2.0, live)

These checks ran on the **1.2.0 (build 5)** build on the same macOS 27.3 Apple Silicon machine, with Accessibility ungranted (fallback mode). The 1.2.1 follow-up to the click checks is in [section 11](#11-real-mouse-click-interception-v121-live); the 1.2.2 permission-guide localisation re-check is in [section 10.4](#104-permission-guide-localisation-re-check-v122-live).

### 10.1 Language switching (live)

- **Switch sequence:** 简体中文 → English → 日本語 → 한국어 → Русский → English through the top-right pills. Every click applied immediately, with no restart and no relaunch.
- **What switched:** window title, sidebar, Spacing page, Hide page, About page, system-item names and details, the preview strip (`拼` / `周三 02:56` etc.), and the permission card/steps/feedback. The language switcher remained visible on Spacing, Hide and About. `管理` listed only icon spacing and hide icons; there was no language entry in the sidebar, no separate language page, and no language item in the app menu or menu-bar menu.
- **Dynamic feedback:** while untrusted, **重新检查** was clicked in Russian (check time `05:00:29`) and showed Russian feedback; switching to English re-rendered the same feedback in English (same check time, English template). Permission feedback is derived from `AccessibilityFeedback`, not stored as fixed text.
- **Persistence and default:** with the app in English, quit + relaunch kept English and `defaults read com.zta.MenuBarStudio appLanguage` was `en`. Fresh defaults on this Chinese (zh) system fell back to Simplified Chinese.
- **Layout:** the Japanese app name `メニューバー工房` fit the sidebar on one line; the Russian sidebar label `Интервал значков` scaled to one line; the top-right switcher fit with English and Russian labels. Captured screenshots for the representative pages and the five-language montage looked fine.
- **Not checked exhaustively:** not every page × language combination (3 pages × 5 languages) was visually inspected; menus, tooltips and the status-bar menu are built from the localised tables and were reviewed in code, but were not observed in every language. Translation quality was not reviewed by native speakers.
- **Label policy in the permission guide (1.2.0; superseded in 1.2.2):** in en/ja/ko/ru the macOS 27.3 system labels were displayed in that language with the original Chinese label in parentheses (for Chinese macOS), while app-owned labels were translated normally; the About → 权限与隐私 paragraph used target-language system names only. 1.2.2 removed the Chinese parentheticals and uses only the real macOS names for each language — see [section 10.4](#104-permission-guide-localisation-re-check-v122-live).

### 10.2 Permission primary-button timing (live)

- **1.1.1 problem reproduced:** clicking **打开授权设置…** could take ~8–10 s before System Settings appeared, and it opened at the General pane rather than `系统与 App 保护覆盖`. **重新检查** worked only when the app window was active; a first click on an inactive window may just activate the window. In the 1.1.1 pass the prompt call had been fast (cache), so the earlier check passed. This was the prompt call; it is separate from the 1.2.0–1.2.1 hit-testing bug (section 11).
- **Root cause:** `AccessibilityPermission.beginGrantFlow()` still called `AXIsProcessTrustedWithOptions(prompt: true)` before `openSettings()`. On macOS 27.3 this call is suppressed and can block ~8–10 s; it also raced the direct URL open and could open the General pane.
- **1.2.0 change — what it did and did not fix:** `beginGrantFlow()` now only calls `openSettings()`; `AXIsProcessTrustedWithOptions` is no longer called anywhere in `Sources/` (only mentioned in a comment explaining why). Direct pane opening from the correct-pane button was verified via the Accessibility action (`AXPress`): System Settings opened at the `系统与App保护覆盖` pane in **~1.7 s**, and **重新检查** feedback and the activation refresh worked. **However, 1.2.0's click checks used `AXPress`/window-directed automation, not a real mouse click on the active Spacing card.** Real mouse clicks on the Spacing page were still swallowed by the decorative preview's hit-test overlap (see [section 11](#11-real-mouse-click-interception-v121-live)); the 1.2.0 claim that the primary button was fixed for real clicks was therefore incomplete. Real clicks became effective in 1.2.1 (~0.2 s).
- **Consequence:** no Accessibility request is registered, so the app may not appear under Recently Requested; the card's step 2 says to use **选择 App…** when it is not listed.
- **Still not verified:** the actual grant and live AX inventory (see [section 6.3](#63-what-was-not-exercised-live)); the permission stayed ungranted.

### 10.3 Translation-table validation

`python3 Scripts/check_localization.py` on the 1.2.0 tables (rules at that release):

- all five tables (`zh-Hans`, `en`, `ja`, `ko`, `ru`) have **210/210 keys**, with identical key sets;
- printf placeholder multisets match across all languages for every key;
- no empty values and no stray `%`;
- for `en`, `ko` and `ru`, Han characters appeared only inside `「…」` (the original Chinese label references); Japanese might contain kanji;
- technical tokens (`AXExtrasMenuBar`, `NSStatusItemSpacing`, `com.zta.MenuBarStudio`, …) are preserved.

Those label rules were **superseded in 1.2.2** (en/ko/ru: zero Han characters and zero CJK punctuation; ja: no Chinese labels/notes) — see [section 10.4](#104-permission-guide-localisation-re-check-v122-live). The script checks consistency, not translation quality. A few keys are unused after the old language page was removed; they are harmless.

### 10.4 Permission-guide localisation re-check (v1.2.2, live)

**What changed.** All six permission-flow strings in `en`, `ja`, `ko` and `ru` (plus the About → 权限与隐私 paragraph) were rewritten with the real macOS 27.3 System Settings names for each language; the 1.2.0/1.2.1 Chinese parentheticals and “Chinese UI” notes were removed. Korean quotation marks were normalised to Korean quotes; the remaining `「≪」` in English became `“≪”`. No code or layout changed.

**Sources.** The labels were taken from the installed macOS 27.3 `SecurityPrivacyExtension.appex/Contents/Resources/Localizable.loctable` and cross-checked against Apple's localized support article for each language ([en-us](https://support.apple.com/en-us/149699), [ja-jp](https://support.apple.com/ja-jp/149699), [ko-kr](https://support.apple.com/ko-kr/149699), [ru-ru](https://support.apple.com/ru-ru/149699)) and an [English MacWhisper walkthrough](https://docs.macwhisper.com/article/62-dictation-on-macos-273-allowing-macwhisper-in-system-app-protection-override). Examples of the real labels now used: ja 「システムとアプリの保護の上書き」 / 「システム保護を上書き」 / 「最近の要求」 / 「アプリを選択…」; ko “시스템 및 앱 보호 기능 오버라이드” / “시스템 보호 기능 오버라이드” / “최근 요청” / “앱 선택…”; ru «Обход защиты системы и приложений» / «Обойти защиту системы» / «Недавно запрошено» / «Выбрать приложение…»; en “System & App Protection Override” / “Override System Protections” / “Recently Requested” / “Choose App…”.

**Strict checker.** `python3 Scripts/check_localization.py` passes all five 210-key tables. In addition to the 1.2.0 checks (key parity, placeholder multiset, non-empty values, no stray `%`):

- `en`, `ko`, `ru`: zero Han characters (U+4E00–U+9FFF) and zero CJK punctuation (U+3000–U+303F, U+FF00–U+FFEF) anywhere in any translation value (the keys remain the Chinese source strings);
- `ja`: a forbidden list of Chinese system labels/notes (e.g. 隐私与安全性, 系统与App保护覆盖, 最近请求, 选择 App, 应用程序, 修改设置, 中文, 中国語) must not occur; kanji, kana and Japanese punctuation are allowed.

**Live re-check (1.2.2, build 7).** Switched through all five languages via the top-right switcher:

- **en, ko, ru:** the rendered permission card's accessibility text contained **0 Han characters and 0 CJK punctuation**; the real macOS names were shown; the About → 权限与隐私 paragraph was fully target-language.
- **ja:** the card showed the official Japanese labels (「システムとアプリの保護の上書き」, 「最近の要求」, 「アプリを選択…」, 「システム保護を上書き」, 「設定を変更」) and no Chinese labels/notes.
- **zh-Hans:** still shows the Chinese labels, as expected for the Chinese UI.
- **Screenshots:** `docs/screenshots/permission-card-languages.png` (2076×1472) — a 2×2 montage of the rendered permission card in English / 日本語 / 한국어 / Русский, captured in 1.2.2. Existing screenshots are unchanged (layout did not change; they show the Chinese UI).
- **Not re-checked:** every page × language again; the wider Korean quote normalisation (18 keys) was validated by the checker but not individually re-inspected on every page. Permission remains ungranted; the live AX inventory is still unverified.

## 11. Real-mouse click interception (v1.2.1, live)

### 11.1 Problem and reproduction (1.2.0)

A user reported that the permission-card buttons on the **Icon Spacing** page still did nothing after 1.2.0, while the Hide-page buttons worked. Investigation on macOS 27.3 with real mouse input and event logs showed:

- A real system click at the centre of **重新检查** reached the window: the app logged `sendEvent leftMouseDown/Up, active=1 key=1` (app active, window key), but no button action ran and no feedback appeared.
- `AXPress` on the same buttons always ran the action; the Hide-page card (no preview below it) worked with real clicks too.
- **Root cause:** the decorative `MenuBarPreview` immediately below the permission card on the Spacing page draws oversized blurred glow circles (320 / 280 / 220 px, blur 85–95) and a shadow inside its background. `.clipShape` clipped their drawing but **not their hit-test area**, which extended upward over the permission card and swallowed mouse clicks on both buttons. This is a SwiftUI hit-testing overlap — not button logic and not the prompt API. The 1.2.0 prompt-API removal was real and separate (section 10.2).

### 11.2 Fix (1.2.1)

- `SpacingPage`: `MenuBarPreview(spacing:padding:).allowsHitTesting(false)` — the preview is decorative only. The Hide page has no preview; nothing changed visually.
- `AppDelegate`: the main window is now `FirstClickWindow` (an `NSWindow` subclass) which activates the app and calls `makeKey()` before dispatching an inactive `leftMouseDown`, so a first click on an inactive window can reach a button.
- `AppModel.handleAppBecameActive()`: ignores the `didBecomeActive` caused by the same click when `accessibilityFeedback == .settingsOpened` and the last check is < 1.2 s old, keeping the `已打开…` confirmation visible; a later return from System Settings still produces a fresh `.notTrusted` result.

### 11.3 Real-mouse verification (1.2.1, live)

With the Spacing window active and key on macOS 27.3, using real system clicks at the button centres:

- **重新检查:** the action ran and the card showed the timestamped `尚未检测到授权（… 检查）` feedback.
- **打开授权设置…:** the action ran; System Settings opened on the `系统与App保护覆盖` pane (the settings process was present after ~0.2 s; the pane title was confirmed after loading, ~1.5–2.6 s), and the `已打开「系统与 App 保护覆盖」页面…` feedback was visible. The activation notification from the click did not overwrite it (sticky for ~1.2 s).
- **Hide page:** unchanged — real clicks already worked (no preview).
- **Prompt API:** `AXIsProcessTrustedWithOptions` is still absent from `Sources/` (only a comment); the 1.2.0 removal is kept.
- **Layout:** unchanged from 1.2.0 for all languages (the fix is hit-testing only).

### 11.4 What is not verified

- Real clicks were tested on an **active, key** Spacing window. The inactive-first-click path (`FirstClickWindow`) could not be automated here (the automation cannot click an inactive window) and is code-reviewed only.
- The actual Accessibility grant / live AX inventory remain unverified (permission ungranted; see sections 6.1 and 10.2).
- Not every language or page was re-clicked for this fix; the change is structural (`SpacingPage` hit testing only) and the buttons are the same SwiftUI controls in all languages.

## 12. Known gaps and what is not claimed

- **No automated tests or CI.** Everything above is manual. There is no unit-test target, no snapshot tests and no CI workflow.
- **Live Accessibility inventory is unverified, and the grant itself was not performed** (see [section 6.1](#61-permission-flow-and-button-feedback-v111-live), [section 10.2](#102-permission-primary-button-timing-live) and [section 11](#11-real-mouse-click-interception-v121-live)). The 1.1.1 button flow, the 1.2.0 prompt-API removal (`AXPress`) and the 1.2.1 real-mouse click fix were verified live (real click opens the correct pane in ~0.2 s; sticky `已打开…` note), and the simulated snapshot is a stand-in for real inventory. The inactive-window first-click path (`FirstClickWindow`) was not separately automated. Actual granting requires the Mac password and five warnings; the permission remained ungranted (the earlier `tccutil reset` did not help). Until someone runs the checklist with Accessibility granted, treat the trusted-mode discovery, grant/revoke transitions and blockers as "implemented and partly logic-tested", not "field-proven".
- **Hit-testing regressions are invisible to Accessibility automation.** `AXPress` bypasses hit testing and the Hide page has no preview, so the 1.2.0 automated click check passed while real clicks on the Spacing card failed. Real mouse clicks at the button centre on the Spacing page (and a check that the window is active) are now part of the checklist; inactive-window first clicks remain manual/code-reviewed.
- **Localisation coverage and quality.** All five languages were switched through and the pages listed in [section 10.1](#101-language-switching-live) were checked. The 1.2.2 re-check verified the permission card in all five languages (`en`/`ko`/`ru`: 0 Han / 0 CJK punctuation; `ja`: official Japanese labels) and captured `permission-card-languages.png`. Not every page × language combination was visually inspected, and translations were not reviewed by native speakers. `check_localization.py` verifies consistency and the no-Chinese policy, not wording quality. The macOS names were checked against the installed macOS 27.3 localisation table and Apple's localized support pages, but Apple's wording can change with a macOS update. Five languages only (no RTL, no other locales); macOS system dialogs remain in the system language.
- **One machine, one OS build, one chip.** No parity claim across Macs, macOS 27.0–27.2, Intel (unsupported), multiple displays, notch configurations or display scales.
- **Apply times and the 7 pt overflow threshold are observations**, not benchmarks or guarantees: ~1.1 s per step for 3 apps on the pre-grace sweep build and ~1.5 s for 4 apps on the final build; 7 pt at ~14 icons. No broader performance, memory or CPU measurements were recorded.
- **Third-party apps vary.** Restart behaviour depends on each app; a relaunch can reopen windows or lose in-memory state. Failure is reported, not hidden. Apps that refuse Accessibility are not discovered by the inventory.
- **Hide/reveal cases from earlier passes.** Some rows in [section 5](#5-live-hide-reveal-and-restart-behaviour) were recorded during 1.0.x testing and not individually re-run for every 1.1.0 build; the underlying allow-list code is unchanged except for the blocker gate. The 1.1.0 fallback-mode pass re-ran hiding, reveal, quit/relaunch and spacing restart flows.
- **Screenshots mix builds.** `spacing.jpg`, `about.jpg` and `hide-permission.jpg` are 1.2.0 captures whose appearance is unchanged in 1.2.1/1.2.2 (Chinese UI with the top-right language switcher); `languages.png` is the five-language 1.2.0 montage; `permission-card-languages.png` is the 1.2.2 four-language permission-card montage; `hide.jpg` and the menu bar comparison strips are earlier 1.0.x captures. The old app-list shot does not show the Accessibility card or per-app icon counts (the permission card pushes the app list below the capture window, so the earlier app-list shot is kept).
- **Not notarized.** Release binaries are ad-hoc signed; testing did not cover a notarized distribution, installers, auto-update or App Store review.
- **What would strengthen the evidence:** a live AX pass on at least two Macs with different icon counts (including multi-icon and outside-Applications apps); a permission grant/revoke pass; the same checklist on another macOS 27.x build; repeated runs to check timing variance; a page × language review by native speakers; a fresh-defaults run on a non-Chinese Mac; an inactive-window first-click test; a real-mouse UI harness (AXPress alone missed the hit-testing bug); a label check against the installed macOS localisation resources after each macOS update; and a small UI test harness that could be run in CI.
