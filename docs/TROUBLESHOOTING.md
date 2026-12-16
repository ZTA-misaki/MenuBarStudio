# Troubleshooting

This page covers the problems reported most often: menu bar apps not being detected, the Accessibility permission, the `隐藏暂未生效` ("hidden not in effect") state, spacing that appears to do nothing, and restoring defaults or uninstalling.

The app's UI is Simplified Chinese. Button and message labels from the UI are quoted verbatim so you can match them on screen; English explanations follow.

## Quick diagnostics

The **About** (`关于`) page shows live status for: `系统版本`, `隐藏接口` (available / unavailable), `辅助功能` (granted / not granted / scanning), `当前间距`, and `隐藏状态`.

From Terminal:

```bash
# App version, build and bundle ID
/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' -c 'Print :CFBundleVersion' \
  -c 'Print :CFBundleIdentifier' "/Applications/MenuBar Studio.app/Contents/Info.plist"

# Signature (ad-hoc, not notarized)
codesign -dv --verbose=2 "/Applications/MenuBar Studio.app" 2>&1 | grep -E 'Identifier|Signature|TeamIdentifier'

# Host-level spacing preferences the app reads and writes
defaults -currentHost read -globalDomain | grep -E 'NSStatusItem(Spacing|SelectionPadding)'

# App settings and caches
defaults read com.zta.MenuBarStudio

# Is it running, and which copy?
pgrep -lf MenuBarStudio
```

If the Accessibility switch is on but the app still says `辅助功能未授权`, make sure the copy you granted is the copy that is running (for example `/Applications/MenuBar Studio.app`, not also a copy in `Downloads`). See [Accessibility permission](#accessibility-permission-the-app-does-not-detect-icon-owners).

## Accessibility permission: the app does not detect icon owners

**Symptoms:** the amber card `开启「辅助功能」权限，自动识别这台 Mac 上的全部菜单栏应用` stays on the spacing/hide pages; the hide page never shows `已识别 N 个应用 · M 个菜单栏图标`; apps with several icons show no count; outside-Applications apps do not trigger a blocker.

**What to do**

1. Press **打开系统设置** on the card (or go to **System Settings → Privacy & Security → Accessibility / 系统设置 → 隐私与安全性 → 辅助功能**).
2. Enable **MenuBar Studio** (shown as **菜单栏工坊**).
   - If the app is not in the list, press the **+** button and add `/Applications/MenuBar Studio.app`, or press **授权辅助功能…** on the card to make macOS prompt for it.
   - On the Simplified Chinese **macOS 27.3** UI the relevant list may be labelled **系统与 App 保护覆盖**, described as allowing apps to "控制整台 Mac 和所有 App". That is where Accessibility-style control is granted on that build.
3. Return to MenuBar Studio. It checks trust every 1.5 s, so the card should disappear and the inventory should load within about 2 s — **no restart needed**. You can also press **重新检查**.
4. If it still does not change: quit MenuBar Studio and reopen it. If needed, turn the switch off and on again, or remove the old entry with the **−** button and re-add the app.

**Other things that matter**

- The app requests **only** Accessibility. It does not need Screen Recording, Input Monitoring, Full Disk Access or Automation; granting those will not help.
- **After updating or rebuilding:** builds are ad-hoc signed. If you rebuild from source or install a new release over the old copy, macOS may treat the new binary as a different app and the Accessibility switch may appear off. Remove the old entry with the **−** button if there are duplicates, then re-enable Menu Bar Studio. Expect to re-grant after updates built from source.
- If permission was refused earlier, macOS may not show the prompt again. Use **打开系统设置** and enable it manually.
- Granting the permission is optional. Without it the app runs in a limited fallback mode; see [The app list is empty or incomplete](#the-app-list-is-empty-or-incomplete).

## The app list is empty or incomplete

### In fallback mode (Accessibility not granted)

The app can only guess: running third-party apps located in `/Applications` or `~/Applications` that declare `LSUIElement` or use the accessory activation policy. Background apps that have no visible icon can appear (for example Mos on the test machine), and real menu bar apps can be missing.

- Make sure the app you are looking for is **running** and starts with a menu bar icon. Candidates refresh on launch/terminate events, when you open the picker, and when permission changes.
- If the app is running but missing from the list, grant Accessibility, or add it manually: **添加其他应用…** → search → **添加并隐藏**. The picker lists running third-party apps (it excludes Apple's own apps and Finder).
- Apps in `~/Applications` or `Application Support` are not in the fallback heuristic; they are the very reason v1.1.0 uses the inventory. Grant Accessibility for those.
- If the app is listed but has no visible icon in the menu bar, it may simply have no status item. You can exclude it from spacing restarts with its chip.

### In trusted mode (Accessibility granted)

- The inventory lists apps that currently publish at least one readable item. A running app with no menu bar item is not listed (unless you pinned it or it is a previously known bundle kept by the cache).
- **Apps that refuse Accessibility are not listed as owners.** Their menu bar structure cannot be read. Add them with **添加其他应用…** if you want to hide them; their icon count is unknown, and they are not spacing participants.
- If a menu bar app launched after the app, the list updates after the workspace notification plus the 450 ms debounce (about a second). If it is still missing, launch or quit any app to trigger a scan, open the picker (which refreshes candidates), or restart MenuBar Studio.
- The inventory only sees apps in `NSWorkspace.runningApplications`; menu bar items drawn by a process without a bundle ID are deliberately not listed as an app — they are treated as a hiding blocker (see below) and are not a candidate.
- The list is rebuilt from the live scan; the known-bundle cache can keep an app that was seen before and is not currently running. Stale entries are pruned once the app is running, readable and publishes nothing, after a scan that found at least one owner.

## Hiding is paused (hidden not in effect)

**Symptoms:** the hide page says `隐藏暂未生效 · N 项待处理`, the sidebar says `隐藏未生效`, the pill says `N 项待生效`, and **all icons are still visible**. An amber explanation is shown under the banner.

This is intentional. The macOS hiding API is an allow-list, so anything that cannot be represented safely would be hidden by accident. Instead of risking icons you want to keep, MenuBar Studio releases any assertion and explains what to do.

Read the reason(s) under the banner. They map to these causes:

| Reason shown (Chinese) | Cause | What to do |
| --- | --- | --- |
| `「菜单栏工坊」当前不在 Applications 文件夹中…` | The app itself is running from outside `/Applications`. macOS would hide its own menu bar icon while hiding is active. | Move `MenuBar Studio.app` to `/Applications` and reopen it. Keep it there. |
| `这些应用不在 Applications 文件夹中：…` | One or more **visible** menu bar apps run from outside the allowed locations (`/Applications`, `/System`, `/usr`, `/Library/Apple`). macOS 27 hides such apps even when their bundle is allow-listed. | Move the listed app(s) into `/Applications` and reopen them, quit them, **or** mark them hidden in their tile — an outside app you explicitly choose to hide is allowed. |
| `无法读取这些应用的菜单栏内容，且它们不在 Applications 文件夹中：…` | An app running outside `/Applications` refused Accessibility or timed out, so the app cannot know whether it publishes items. | Quit it, move it to `/Applications` and reopen it, or mark it hidden if that is acceptable. |
| `发现 N 个无法识别所属应用的菜单栏图标（…）…` | A process without a bundle ID owns menu bar items. Such items cannot be named in a bundle allow-list. The first three process names are shown. | Quit those processes; hiding retries automatically. |
| `当前 macOS 版本不支持菜单栏可见性接口（需要 macOS 27）` or another framework error | The private MenuBarClientCore API is missing or changed. | See [Hiding is unavailable](#hiding-is-unavailable). |

**Notes on the outside-Applications cases**

- "Outside Applications" includes `~/Applications`, helpers in `~/Library/Application Support`, apps in Downloads or on external volumes — anywhere not in the allowed prefixes above.
- If you **want** the outside app's icons hidden too, toggle that app's tile on. It is then treated as an intended hidden app and no longer blocks hiding.
- After handling a reason, the app needs an event to re-evaluate: toggle a hide switch, launch or quit an app, or reopen MenuBar Studio. Blockers are not polled on a timer. The common workflow is: **quit the outside app → move it into `/Applications` → reopen it** (this fires workspace notifications), or simply mark it hidden. Granting Accessibility also triggers a re-evaluation.
- If the app itself is outside `/Applications`, pressing **全部显示** or quitting releases any restriction; move the app and reopen.

**Without Accessibility granted**, the unnameable-item, outside-app and unreadable-outside blockers **cannot run** — only the check that MenuBar Studio itself is in `/Applications` runs. Hiding can still be activated in fallback mode, and macOS may hide an outside-Applications app's icons without warning. If you see icons disappear that you did not choose to hide, press **全部显示**, quit the app, move the app into `/Applications`, and grant Accessibility for the full checks.

**If the banner is not blocked and icons still do not disappear**, the restriction may be inactive or unavailable: check the UI status, the About page's `隐藏接口` value, and [Hiding is unavailable](#hiding-is-unavailable). Note that hiding is per app: if the app's icon is gone, all of its icons are gone.

## Hiding is unavailable

**Symptoms:** `隐藏接口` on the About page reads `不可用`; toggling any hide switch produces an error such as `当前 macOS 版本不支持菜单栏可见性接口（需要 macOS 27）` or a framework error message.

- Hiding requires **macOS 27**. The framework (`MenuBarClientCore.framework`) and the `MBSystemItemIdentifier` IDs are private and undocumented; a future macOS update may change them. The app loads them at runtime and reports the failure instead of crashing. Spacing and Accessibility features keep working.
- Check that you are on macOS 27 and that the app is up to date; if the problem appeared right after a macOS update, the API likely changed. Report it (see [CONTRIBUTING.md](../CONTRIBUTING.md#bug-reports)).
- If the About page says the interface is available but the error mentions activation, try `全部显示`, quit and reopen the app. Some failures come from the system rejecting a configuration; the error text is shown verbatim.
- Notarization/signing is unrelated: the same private API is used by an ad-hoc signed build.

## Overflow indicator: icons folded

A `≪` indicator means macOS ran out of room for all icons at the current spacing and folded some of them, starting from the left of the status area.

- Lower the spacing: with the test machine's ~14 icons, 0–6 pt kept everything visible and 7 pt and above folded icons. The threshold depends on **your** icon count, icon widths and display.
- Or hide a few items first (then the remaining icons have more room).
- Every spacing step still produces a layout change even when folding occurs; the `≪` is macOS's overflow handling, not an error.
- `menubar-overflow.png` in `docs/screenshots/` shows 6 / 7 / 16 pt for comparison.

## Spacing has no effect, is slow, or reports failures

**First, the things that are normal**

- **System icons do not move.** On macOS 27, Wi‑Fi, battery, Control Center, clock, etc. keep system-defined spacing. The sliders affect third-party icons. **Weather and the input menu are managed by the system and are not restarted**, so their spacing stays as it was last launched.
- **Only third-party apps that own menu bar items are restarted** (when Accessibility is granted). Apps with no menu bar items, and apps you excluded via the `随间距重启的应用` chips, are left alone.
- **No negative values.** The range is 0–16 pt. Negative `NSStatusItemSpacing` is clamped to 0 by macOS for the variable-length items real apps use; see [TESTING.md](TESTING.md#2-negative-spacing-investigation). Leftover negative values from 1.0.0 are rewritten on launch.
- **A restart is required for the layout to change.** AppKit reads the preference when a status item is created. The app handles this by relaunching participants; it cannot change icons in a process that is not restarted.
- **Selection padding** (`选中边距`) is a subtler effect and may be hard to see with some apps; it too applies after relaunch.

**Checklist**

1. Is **自动应用** on? If not, press **立即应用**. When auto-apply is on, releasing the slider applies immediately; while dragging there is a 430 ms debounce.
2. Wait for the result line. A normal apply takes roughly 1–2 s (about 1.1 s per step for 3 apps on a pre-grace build; about 1.5 s for 4 apps on the final build). Before relaunching, the app waits 300 ms (`/Applications`) or 1.4 s (outside) in case launchd or a parent app respawns it; each app then gets up to about 10 s to come back. All participants are restarted in parallel, so one slow app can extend the total.
3. Check the **随间距重启的应用** chips: is the app you are watching excluded? Is it running and does it own menu bar items? Apps that are not running are not restarted (`已保存设置 · 当前没有需要重启的菜单栏应用`).
4. Check the written value: `defaults -currentHost read -globalDomain | grep -E 'NSStatusItem(Spacing|SelectionPadding)'` should show the values you set. A value written by the app takes effect for an app only after that app is relaunched.
5. In **fallback mode** (no Accessibility), an app outside `/Applications` is not in the heuristic list and will not be restarted; apps guessed from metadata may be restarted even if they own no icon. Grant Accessibility for owner-accurate restarts.
6. If the result says `已写入设置，但 N 个应用未能自动重启`: the preference is saved; reopen those apps manually, or change the spacing again to retry. If one app consistently fails, exclude it from the chips and relaunch it yourself. An app may refuse to quit, take longer than the wait, or fail to reopen; the app reports this rather than claiming success.
7. If an app restarted but shows the old spacing, quit it completely and reopen it; some apps create status items lazily. For system-managed Weather/input menu items, wait for a login or a system restart if you want them to pick up the value.
8. Use **恢复初始值** to return to the values captured when the app first ran. To remove the override entirely, use the [reset commands](#restore-defaults-and-uninstall) (the keys fall back to the system default; the app shows 16 / 16 when they are absent), or set your own baseline such as 0 / 0 with the sliders. A restart of the participant apps (or a re-login) is needed for the change to be reflected in the menu bar.

**If the layout changes but looks clipped/wrong**, reduce the spacing and see [overflow indicator](#overflow-indicator-icons-folded).

## Gatekeeper: "cannot verify the developer" / app will not open

Release builds are **ad-hoc signed and not notarized**. On first launch macOS may block the app.

1. Right-click (Control-click) `MenuBar Studio.app` in `/Applications` → **Open** → confirm **Open** in the dialog. This is needed only the first time.
2. If the download is quarantined and the right-click route does not work:

   ```bash
   xattr -dr com.apple.quarantine "/Applications/MenuBar Studio.app"
   ```

3. On recent macOS versions you may also need **System Settings → Privacy & Security → Open Anyway**.
4. Download releases only from this repository's Releases page. Building from source is an alternative if you prefer not to run a binary; see the README.

Do not disable Gatekeeper globally. If macOS reports the app is damaged, re-download it; do not run a copy from an untrusted source.

## The app's own icon disappeared, or the app hid itself

- If MenuBar Studio is run from **outside `/Applications`**, macOS 27 would hide its own menu bar icon while the hiding restriction is active. The app normally prevents this: when it detects it is outside `/Applications`, hiding is paused (`隐藏暂未生效`) and the reason says so.
- If hiding was already active and you then **moved the app out of `/Applications`** (or launched it from another location), its icon may disappear before the next re-evaluation. To recover:
  1. Quit the app from its window (`退出应用`) or with `⌘Q`, or run `pkill -x MenuBarStudio` if the window/icon is not reachable.
  2. Move `MenuBar Studio.app` back into `/Applications`.
  3. Reopen it; hiding resumes from your saved selections, and the blocker no longer applies.
- If the main window is hidden too, quit with `pkill -x MenuBarStudio` and relaunch from `/Applications`. Quitting always releases the hiding assertion, so all menu bar icons come back.
- **全部显示** (or `全部恢复显示` in the sidebar) also releases the assertion without quitting.

## Restore defaults and uninstall

Quit the app first — quitting releases the hiding restriction and restores every hidden icon.

```bash
# 1. Quit (releases the hiding assertion)
pkill -x MenuBarStudio

# 2. Reset all app settings and caches (hidden sets, pins, exclusions, known bundles, counts, initial values)
defaults delete com.zta.MenuBarStudio

# 3. Reset the per-host spacing preferences to the system default
defaults -currentHost delete -globalDomain NSStatusItemSpacing
defaults -currentHost delete -globalDomain NSStatusItemSelectionPadding
```

- Running menu bar apps only adopt the spacing change when they are relaunched; **sign out and back in** to be sure everything is back to system defaults.
- `NSStatusItemSpacing` and `NSStatusItemSelectionPadding` are shared per-host preferences. Other menu bar tools on your Mac may write the same keys; deleting them resets the value for everyone (they fall back to the system default).
- Apart from the app bundle, the system's Accessibility (TCC) entry and macOS's own window-frame preference, the only data MenuBar Studio stores is in the preferences listed above. If you want to remove the Accessibility grant as well, turn it off (or remove the entry) in **System Settings → Privacy & Security → Accessibility**.

To **uninstall** after resetting:

```bash
rm -rf "/Applications/MenuBar Studio.app"
```

Optionally also remove any downloaded release archive. To remove just the saved state without resetting spacing, run only step 2 above. To keep your hidden selections but reset spacing, run only step 3.

Verify afterwards:

```bash
defaults -currentHost read -globalDomain | grep -E 'NSStatusItem(Spacing|SelectionPadding)' || echo "spacing keys removed"
defaults read com.zta.MenuBarStudio 2>&1 | head
```

## Still stuck?

- Re-read [Compatibility and limitations](../README.md#compatibility-and-limitations) in the README.
- Search existing issues, then open a bug report using the repository's issue template. Include: app version/build, macOS version and build, chip, whether Accessibility was granted, what your menu bar looks like (how many items, which multi-icon apps, anything outside `/Applications`), exact steps and what you saw, and the relevant bits of `defaults read com.zta.MenuBarStudio` and `defaults -currentHost read -globalDomain`. Redact anything personal.
- Security concerns: do not open a public issue; follow [SECURITY.md](../SECURITY.md).
