# Troubleshooting

Common fixes for MenuBar Studio 1.3.1. Architecture and test evidence: [ARCHITECTURE.md](ARCHITECTURE.md), [TESTING.md](TESTING.md).

## Permission card

On macOS 27.3 macOS no longer shows the old authorization prompt and does not add the app to the list by itself. The card's three steps:

1. Click **打开授权设置…**, then **+** under **系统与 App 保护覆盖** (System & App Protection Override) in **隐私与安全性** (Privacy & Security).
2. Choose **菜单栏工坊** (if absent: **选择 App…** → **应用程序**), choose **覆盖系统保护** (not **选择 Apps**), confirm the warnings, enter your Mac password and click **修改设置**.
3. Return to the window and wait ~1–2 s; press **重新检查** if needed.

- **Wrong choice:** if you chose **选择 Apps**, remove the entry with **−** and add it again with **覆盖系统保护**. Limited access is not enough.
- **Can't find the app:** the app no longer registers a request (since 1.2.0), so it may not appear under **最近请求 / Recently Requested**; use **选择 App…** → **应用程序** → 菜单栏工坊. Grant the copy running from `/Applications`.
- **Feedback:** after **打开授权设置…** the card shows `已打开设置页，请按上方步骤操作。`; **重新检查** shows `尚未检测到授权（HH:mm:ss 检查）· 请按上方步骤操作。`, a granted confirmation, or `已检测到授权，正在读取这台 Mac 的菜单栏清单…`. The full explanation is behind **为什么需要辅助功能？**.
- **Buttons on the Icon Spacing page do nothing:** fixed in 1.2.1; real mouse clicks on the compact card were re-verified in 1.3.0. If it still happens, update to 1.3.1, click the window once to activate it, and retry. On 1.2.0 this was the preview hit-test bug.
- **Chinese labels in a non-Chinese card:** fixed in 1.2.2 (real macOS 27.3 names for each language). If you see one on 1.3.1, report the interface language with a screenshot.
- **Permission not detected:** `tccutil reset Accessibility com.zta.MenuBarStudio` only clears an existing grant; it does not add the app. After rebuilding or replacing the app, macOS may treat the ad-hoc-signed binary as new — remove the old entry with **−** and add the new build again. Revoking: remove the entry with **−**.
- **Fallback mode:** without the grant, spacing and hiding still work and the app list is estimated from running apps. The live AX inventory is unverified (permission was never granted on the build machine).

## Language

- The only language control is the top-right segmented switcher (globe + `语言设置` + five native names): 简体中文, English, 日本語, 한국어, Русский. It switches everything immediately and saves `appLanguage`; there is no sidebar, page or menu language entry.
- Reset: quit the app, then `defaults delete com.zta.MenuBarStudio appLanguage` (or `defaults delete com.zta.MenuBarStudio` for all settings). Valid raw values: `zh-Hans`, `en`, `ja`, `ko`, `ru`.
- Default: the first supported language in macOS preferred languages, else Simplified Chinese. A missing translation falls back to Simplified Chinese, then to the raw key.
- If a non-Chinese permission card shows a Chinese label or note on 1.3.1+, that is a bug — report the interface language with a screenshot.

## Hiding

- **`隐藏暂未生效 · N 项待处理` / `隐藏未生效`:** hiding is paused because it cannot be represented safely; all icons stay visible. Read the reasons on the Hide page:
  - MenuBar Studio itself is outside `/Applications` → move it into `/Applications` and reopen.
  - A visible third-party app runs outside `/Applications` → move it into `/Applications` and reopen, quit it, or mark it hidden.
  - An app outside `/Applications` has an unreadable menu bar → quit it or grant it Accessibility access.
  - Items with no identifiable owner (unnameable) → quit those processes.
  Blockers are not polled; quit and reopen the app after fixing a blocker.
- **Hiding does not survive quitting:** by design. The restriction is held only while the app runs; quitting, a crash or **全部显示** restores every icon. There is no background daemon.
- **Clock, microphone/camera indicators or Notification Center change:** system behaviour of the same mechanism; quitting or **全部显示** restores it. Hiding the clock item removes the time.
- **Not per icon:** hiding applies to a whole app/bundle or a built-in system item. The 9 selectable system items and 4 system-extra groups are listed on the Hide page.
- **After an update:** ad-hoc signing means a new build may need a fresh grant; remove the stale entry with **−** and re-add it as above.

## Spacing

- **System icons don't move:** macOS 27 fixes spacing for its own icons; only third-party menu bar icons are affected. Weather and the input menu are system-managed and are not restarted.
- **Do I need Accessibility?** No for spacing itself; without it the list of apps to restart is estimated. With the grant, only real third-party owners are restarted.
- **`≪` appears:** with many icons, large spacing can fold items behind `≪`. Lower the spacing or hide a few icons. On the test machine (~14 icons), 0–6 pt kept all visible and ≥7 pt folded.
- **Range is 0–16 pt:** negative values were removed in 1.0.1 because real (variable-length) status items clamp negative spacing to 0.
- **Restarts:** releasing a slider writes `NSStatusItemSpacing` and `NSStatusItemSelectionPadding` and relaunches only third-party apps that own items; this can briefly flicker menus or reopen windows. Exclude an app with its chip if needed. `恢复初始值` returns to the first-run baseline; turn off auto-apply and use `立即应用` for manual control.
- **Scroll jank on Icon Spacing:** fixed in 1.3.0 (the pulsing preview-footer dot inside the scroll view was removed). Update; if you still see jank on a specific Mac, report the macOS build and display setup.

## Install, reset and uninstall

- **Install from the DMG:** open `MenuBar-Studio-1.3.1.dmg`, drag `MenuBar Studio.app` onto the `Applications` shortcut (or into `/Applications`), then eject the volume. A zip is also available as an alternative; `SHA256SUMS.txt` lists checksums.
- **"Cannot verify the developer" / quarantined:** right-click the app → **Open**, or run `xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"`. Releases are ad-hoc signed and not notarized; download only the DMG or zip from this repository's Releases page, or build from source.
- **Run it from `/Applications`:** macOS 27 hides apps from other locations while hiding is active, and MenuBar Studio pauses hiding if it runs elsewhere.
- **Reset settings:**
  ```bash
  pkill -x MenuBarStudio
  defaults delete com.zta.MenuBarStudio
  defaults -currentHost delete -globalDomain NSStatusItemSpacing
  defaults -currentHost delete -globalDomain NSStatusItemSelectionPadding
  ```
- **Uninstall:** `rm -rf "/Applications/MenuBar Studio.app"` (plus the reset commands). Remove the Accessibility entry with **−** if you no longer want it. `defaults delete com.zta.MenuBarStudio` also removes `appLanguage`; to reset only the language, delete `appLanguage`.
- **Rebuild or replace:** ad-hoc signing means macOS may treat a new build as a new app; remove the stale Accessibility entry with **−** and add it again.

## Still stuck?

Search existing issues, then open a bug report with the template. Include: app version/build, macOS version/build, chip, interface language, Accessibility state, whether real mouse clicks work on both permission-card buttons, menu bar layout (count, multi-icon apps, apps outside `/Applications`), steps and what you saw. Redact personal information.
