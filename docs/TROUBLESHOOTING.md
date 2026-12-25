# Troubleshooting

Common fixes for MenuBar Studio 1.4.2. Architecture and test evidence: [ARCHITECTURE.md](ARCHITECTURE.md), [TESTING.md](TESTING.md).

## Requirements & compatibility

- **macOS 14 Sonoma or later, Apple Silicon.** Tested on macOS 27.3; 1.4.2 is built with target `arm64-apple-macos14.0`.
- **macOS 27:** full feature set, including native per-item hiding.
- **macOS 14–26:** icon spacing, inventory, five languages and the UI work; native per-item hiding does not exist, so Hide Icons offers **Separator hiding (experimental)** (one section, not per item). See [Hiding](#hiding).
- **OS updates:** every launch re-detects the macOS version and re-probes the native visibility framework. If a future update removes it, the app selects the experimental separator fallback where eligible or shows an unavailable explanation — no reinstall is needed. A future macOS that changes private APIs or system settings labels may still need an app update; the permission card includes a renamed-pane fallback hint.
- **Old macOS not yet real-device tested:** the three routes and legacy UI were exercised on 27.3 using the `--os-override` QA switch, not on a real macOS 14–26 Mac. Please report the exact macOS build if something differs.

## Permission card

The card detects the running macOS and is selected from one of three flows. Click **查看授权步骤** to expand the matching guide (it prints `已按 macOS <version> 自动匹配授权指引。` so you can confirm which guide was selected), then click **打开授权设置…** and follow the steps; the card confirms the page opened and re-checks trust automatically every 1.5 s.

### macOS 27.3 and later — System & App Protection Override

macOS 27.3 no longer shows the old authorization prompt and does not add the app to the list by itself.

1. Click **打开授权设置…**, then **+** under **系统与 App 保护覆盖** (System & App Protection Override) in **隐私与安全性** (Privacy & Security).
2. Choose **菜单栏工坊** (if absent: **选择 App…** → **应用程序**), choose **覆盖系统保护** (Override System Protections) — not **选择 Apps** — confirm the warnings, enter your Mac password and click **修改设置**.
3. Return to the window and wait ~1–2 s; press **重新检查** if needed.

- **Wrong choice:** if you chose **选择 Apps**, remove the entry with **−** and add it again with **覆盖系统保护**. Limited access is not enough.
- **Can't find the app:** the app no longer registers a request on 27.3, so it may not appear under **最近请求 / Recently Requested**; use **选择 App…** → **应用程序** → 菜单栏工坊. Grant the copy running from `/Applications`.
- **Do not rely on the old prompt on 27.3+:** it is suppressed here and can block ~8–10 s while opening the wrong pane. 1.4.0+ only calls it on macOS 14–27.2.

### macOS 27.0–27.2 — Device Control and Data Access

1. Click **打开授权设置…**; if the system prompt appears, click **打开系统设置** (Open System Settings).
2. In **隐私与安全性 → 设备控制与数据访问** (Device Control and Data Access), turn on **菜单栏工坊**; if it isn't listed, click **+** and add it from **Applications**.
3. Return to the window; trust is detected in ~1–2 s. If it still doesn't take effect, quit and reopen the app.

### macOS 14–26 — Accessibility

1. Click **打开授权设置…**; if the system prompt appears, click **打开系统设置**.
2. In **隐私与安全性 → 辅助功能** (Accessibility), turn on **菜单栏工坊**; if it isn't listed, click **+** and add it from **Applications**.
3. Return to the window; trust is detected in ~1–2 s. If it still doesn't take effect, quit and reopen the app.

### After a macOS update / general fixes

- **A pane or option name looks different:** the app's fallback hint says to look under **隐私与安全性** for the Accessibility or app-control permission. The app re-detects the version each launch; if a future macOS renames things again, use the closest matching pane or open an issue with the version and a screenshot.
- **Permission not detected:** `tccutil reset Accessibility com.zta.MenuBarStudio` only clears an existing grant; it does not add the app. After rebuilding or replacing the app, macOS may treat the ad-hoc-signed binary as new — remove the old entry with **−** and add the new build again. Revoking: remove the entry with **−**.
- **Feedback:** after **打开授权设置…** the card shows `已打开设置页，请按上方步骤操作。`; **重新检查** opens the steps automatically and shows `尚未检测到授权（HH:mm:ss 检查）· 请按上方步骤操作。`, a granted confirmation, or `已检测到授权，正在读取这台 Mac 的菜单栏清单…`. The full explanation is behind **为什么需要辅助功能？**.
- **Permission card buttons do nothing:** fixed in 1.2.1; real mouse clicks on the compact card were re-verified in 1.3.0, 1.4.0 and 1.4.1. If it still happens, update to 1.4.2, click the window once to activate it, and retry.
- **Fallback mode:** without the grant, spacing still works and the app list is estimated from running apps. On macOS 27 hiding still works in fallback mode; the experimental separator hide on older systems needs no Accessibility. Live `AXExtrasMenuBar` inventory is unverified (permission was never granted on the build machine).

## Hiding

### macOS 27 — native per-item hiding

- **`N 项待生效` / `隐藏未生效`:** hiding is paused because it cannot be represented safely; all icons stay visible. Read the reasons in the **隐藏图标** section:
  - MenuBar Studio itself is outside `/Applications` → move it into `/Applications` and reopen.
  - A visible third-party app runs outside `/Applications` → move it into `/Applications` and reopen, quit it, or mark it hidden.
  - An app outside `/Applications` has an unreadable menu bar → quit it or grant it Accessibility access.
  - Items with no identifiable owner (unnameable) → quit those processes.
- **Hiding does not survive quitting:** by design. The restriction is held only while the app runs; quitting, a crash or **全部恢复显示** restores every icon. There is no background daemon.
- **Clock, microphone/camera indicators or Notification Center change:** system behaviour of the same mechanism; quitting or **全部恢复显示** restores them. Hiding the clock item removes the time.
- **Not per icon:** hiding applies to a whole app/bundle or a built-in system item. The 9 selectable system items and 4 system-extra groups are listed in the **隐藏图标** section.
- **Private API:** native hiding uses the macOS 27 `MenuBarClientCore` visibility framework. 1.4.2 probes it at runtime on every launch and never calls it on macOS 14–26; if it disappears after an update, the app degrades instead of crashing.

### macOS 14–26 — Separator hiding (experimental)

- In the **隐藏图标** section, the per-item toggles are replaced by **隐藏图标需要 macOS 27** plus **分隔条隐藏（实验性）**. Spacing, inventory, permissions and languages still work in their sections of the same page.
- **How:** turn on **隐藏左侧图标**. A ↔ separator appears in the menu bar and is expanded (bounded at ≤ 4000 pt), pushing every icon to its left off-screen. It is **section-based, not per-item** — including system icons left of the separator.
- **Choosing the boundary:** turn the switch off so the separator collapses to a small ↔ icon; hold **⌘** and drag it to the desired place, then turn the switch on again. Its position is remembered by macOS (`NSStatusItem` autosave name); if it isn't visible, quit and reopen the app and try again.
- **Restoring:** turn the switch off, click **全部显示** (or the legacy toggle), or quit the app. Quitting removes the separator entirely; all icons return. Persisted per-item selections from a macOS 27 install are kept but not applied here.
- **Limitations:** experimental; no private APIs and no Accessibility permission; the expanded width is bounded to avoid the memory blow-up seen with very large lengths on macOS 26; Live Activities or very wide displays may behave differently; macOS 27 does not use this method because expanded-length hiding no longer works there.
- **If it doesn't hide anything:** verify the separator is left of the icons you want gone (and that it is expanded while the switch is on). On macOS 27 this method is intentionally not offered; use native hiding instead.

## Spacing

- **Which systems:** spacing works on macOS 14–27 through `NSStatusItemSpacing` plus relaunching third-party owners. (The ineffective `NSStatusItemSelectionPadding` / “选中边距” slider was removed in 1.4.1; a leftover value is deleted automatically on launch.) macOS 27 fixes spacing for its own icons; on macOS 14–26 built-in icons may only adopt the new spacing after logging in again, and the app never restarts system agents.
- **Do I need Accessibility?** No for spacing itself; without it the list of apps to restart is estimated. With the grant, only real third-party owners are restarted.
- **`≪` appears:** with many icons, large spacing can fold items behind `≪`. Lower the spacing (or hide a few icons on macOS 27).
- **Range is 0–16 pt:** negative values were removed in 1.0.1 because real (variable-length) status items clamp negative spacing to 0.
- **Restarts:** releasing a slider writes the prefs and relaunches only third-party apps that own items; this can briefly flicker menus or reopen windows. Exclude an app with its chip if needed. `恢复初始值` returns to the first-run baseline; turn off auto-apply and use `立即应用` for manual control.
- **No mock preview (since 1.4.1):** the real menu bar is the preview; the old mock strip and “拖动即预览” badge were removed. Drag the slider and watch the real menu bar.
- **Scroll jank:** fixed in 1.3.0; the single-page dashboard (1.4.1) no longer contains the old preview/sidebar animations. Update if you still see jank; report the macOS build and display setup.

## Install & reset

- **Install from the DMG:** open `MenuBar-Studio-1.4.2.dmg`, drag `MenuBar Studio.app` onto the `Applications` shortcut (or into `/Applications`), then eject the volume. A zip and `SHA256SUMS.txt` are attached to the release.
- **"Cannot verify the developer" / quarantined:** right-click the app → **Open**, or run `xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"`. Releases are ad-hoc signed and not notarized; download only from this repository's Releases page, or build from source.
- **Run it from `/Applications`:** macOS 27 hides apps from other locations while hiding is active, and MenuBar Studio pauses hiding if it runs elsewhere. The legacy separator hide on macOS 14–26 does not have this restriction.
- **Reset settings:**
  ```bash
  pkill -x MenuBarStudio
  defaults delete com.zta.MenuBarStudio
  defaults -currentHost delete -globalDomain NSStatusItemSpacing
  ```
  Malformed QA overrides can be cleared with `defaults delete com.zta.MenuBarStudio qaOSOverride`; normal builds never set it.
- **Uninstall:** `rm -rf "/Applications/MenuBar Studio.app"` (plus the reset commands). Remove the Accessibility entry with **−** if you no longer want it.
- **Rebuild or replace:** ad-hoc signing means macOS may treat a new build as a new app; remove the stale Accessibility entry with **−** and add it again.

## Still stuck?

Search existing issues, then open a bug report with the template. Include: app version/build (1.4.2 / 12), macOS version/build, chip, interface language, Accessibility state, whether real mouse clicks work on both permission-card buttons, menu bar layout, and what you saw. For macOS 14–26 issues, say whether the experimental separator hide was on and whether the ↔ separator was visible.
