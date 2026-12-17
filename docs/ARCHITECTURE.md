# Architecture

This document describes how MenuBar Studio 1.2.2 is put together: the inventory that discovers menu bar owners on an arbitrary Mac, how candidate lists are derived, how spacing is applied and how hiding is activated (and paused) safely. It also records the negative-spacing research that shaped the slider range.

The app is a single, non-sandboxed macOS 27 app bundle. It is built directly with `swiftc` and `clang` from `Sources/` (there is no Xcode project) and links only system frameworks: AppKit, SwiftUI, Combine, Foundation, ApplicationServices and Darwin. Hiding additionally loads a private system framework at runtime; see [Visibility](#7-visibility).

## 1. Design principles

- **Discover, don't assume.** No application names, bundle identifiers or icon counts are hard-coded for third-party apps. The live Accessibility inventory is the source of truth when Accessibility is granted; a generic metadata heuristic covers the untrusted case.
- **One model, one main actor.** `AppModel` (`@MainActor`) owns all user-visible state and mutations. Service types are stateless or own only their own assertion handle.
- **Never over-hide.** The visibility API is an allow-list. If the visible menu bar cannot be represented safely, the app releases any assertion and keeps every icon visible rather than hiding something the user did not choose.
- **Release what you take.** The hiding assertion lives only as long as the process (or until "Show All"); spacing is a host preference and persists by design.
- **Report honestly.** Restart failures, unavailable private APIs and safety blockers are shown to the user instead of being swallowed.
- **No third-party code, no network.** The only subprocess the app deliberately runs is `/usr/bin/open` to relaunch apps it restarts.

## 2. System at a glance

```mermaid
flowchart TD
    W["NSWorkspace.runningApplications<br/>(launch / terminate notifications)"] --> D["MenuBarInventory.descriptors()"]
    D --> S["MenuBarInventory.scan()<br/>global queue · concurrentPerform · AX timeouts"]
    S --> I["MenuBarInventorySnapshot<br/>owners · unreadableApps · unnameable items"]
    I --> C["MenuBarAppDetector.candidateApps()"]
    K[("UserDefaults<br/>knownMenuBarBundles · knownItemCounts")] --> C
    C --> F["AppModel.candidates / otherApps"]
    F --> G["Spacing participants<br/>SpacingService.apply()"]
    G --> H[("ByHost global domain<br/>NSStatusItemSpacing · NSStatusItemSelectionPadding")]
    G --> R["Relaunch third-party owners<br/>SIGTERM → open -g -a"]
    I --> B["AppModel.visibilityBlockers()"]
    K -.-> B
    F --> B
    B --> V["VisibilityService.apply()"]
    V --> M["VisibilityShim.m → MenuBarClientCore<br/>MBAssessmentModeAssertion (allow-list)"]
    X["hiddenSystemIDs · hiddenSystemBundles · hiddenAppBundles"] --> V
```

The diagram shows data flow for inventory, spacing and hiding; the UI language layer (§11) sits above the views and derives text for the current language.

The main pieces:

| Piece | File | Role |
| --- | --- | --- |
| `AppModel` | `Sources/Models/AppModel.swift` | Single source of truth: language, spacing, hidden sets, inventory, candidates, blockers, persistence |
| `AppLanguage` / `L10n` | `Sources/Localization/Localization.swift` | Five languages, JSON tables, fallback chain, `t` / `f` formatting, `String.localized` |
| `LanguageSwitcher` | `Sources/Views/LanguageSwitcher.swift` | The top-right segmented language control (the only language setting) |
| `MenuBarInventory` | `Sources/Services/MenuBarInventory.swift` | Parallel `AXExtrasMenuBar` scan, owner/unreadable/unnameable classification, location check |
| `MenuBarAppDetector` | `Sources/Services/MenuBarAppDetector.swift` | Candidate list from the inventory (or fallback heuristic), picker list |
| `SpacingService` | `Sources/Services/SpacingService.swift` | Writes host preferences; relaunches participants and waits for them |
| `HostPreferences` | `Sources/Services/HostPreferences.swift` | `CFPreferences` access to the per-host global spacing keys |
| `VisibilityService` | `Sources/Services/VisibilityService.swift` | Assertion lifecycle and state reporting |
| `VisibilityShim` | `Sources/Services/VisibilityShim.h/.m` | Objective-C runtime bridge to the private framework |
| `AccessibilityPermission` | `Sources/Services/AccessibilityPermission.swift` | `AXIsProcessTrusted` and permission-pane URL; opens the pane directly (no prompt API) |
| `Shell` | `Sources/Services/Shell.swift` | Minimal timed `Process` helper (only `/usr/bin/open`) |
| SwiftUI views | `Sources/Views/*.swift` | Spacing page, hide page, permission card, about page, shared components |
| `AppDelegate` | `Sources/AppDelegate.swift` | Window, status item, menus, app lifecycle, AppKit localisation refresh |
| Translation tables | `Resources/Localization/*.json` | `zh-Hans`, `en`, `ja`, `ko`, `ru` — 210 keys each, keyed by the original Chinese UI string |

## 3. Process lifecycle and threading

`main.swift` enters `NSApplication` and creates `AppDelegate` on the main actor. `AppModel.init` resolves the interface language (`appLanguage` → saved raw value, else `AppLanguage.defaultLanguage()`) and sets `L10n.current` before any view is built. `applicationDidFinishLaunching` sets the dark appearance, builds the menu, calls `AppModel.start()`, creates the main window (`NSHostingView<RootView>`) and the menu bar `NSStatusItem`, and shows the window; it then installs the `appLanguageDidChange` observer. Closing the last window does not quit (`applicationShouldTerminateAfterLastWindowClosed` returns `false`); the app stays in the menu bar and Dock (`.regular` activation policy). `applicationWillTerminate` calls `AppModel.shutdown()`, which cancels pending tasks, removes the workspace and activation observers, invalidates the permission timer, persists settings and releases the hiding assertion.

`AppModel.start()` (idempotent through a `started` flag):

1. Reads the current host spacing preferences, heals out-of-range raw values (see [Spacing](#6-spacing)), and clamps stored initial values.
2. Loads settings and caches from `UserDefaults` (`initialSpacing`, `initialPadding`, `autoApply`, hidden sets, pinned apps, spacing exclusions, `knownItemCounts`, `knownMenuBarBundles`).
3. Reads Accessibility trust, refreshes the candidate list, and if trusted starts an inventory scan immediately.
4. Installs a 1.5 s repeating `Timer` on the main run loop in `.common` mode to watch trust (`checkAccessibilityStatus`).
5. Observes `NSWorkspace.didLaunchApplicationNotification` and `didTerminateApplicationNotification` on the main queue → `workspaceChanged()`.
6. Observes `NSApplication.didBecomeActiveNotification` on the main queue → `handleAppBecameActive()`, which refreshes the permission check/feedback when the user returns from System Settings.
7. If hiding was active at the last quit, schedules a visibility apply 650 ms after launch (so saved hidden items re-apply).

### Threads and timeouts

| Work | Where it runs | Timeout / debounce |
| --- | --- | --- |
| UI state, `AppModel` methods, candidate refresh, blocker evaluation | Main actor | — |
| Inventory scan (`MenuBarInventory.scan`) | `DispatchQueue.global(qos: .userInitiated)`, one `concurrentPerform` iteration per app | 0.15 s per app, then one retry at 0.5 s (worst case ≈ 0.65 s per app, in parallel; a scan is as slow as the slowest app) |
| App relaunch (`SpacingService.apply`) | Swift `TaskGroup` (cooperative pool); each `restartApp` awaits `Task.sleep` and `NSWorkspace` checks | SIGTERM wait 2.0 s; SIGKILL wait 1.2 s; release pause 180 ms; respawn grace 300 ms in `/Applications` / 1.4 s outside; `open` timeout 12 s (via `Shell`); new-PID wait 10.0 s; settle 700 ms |
| Permission polling | Main run loop timer | 1.5 s |
| Permission check/feedback when returning to the app | `NSApplication.didBecomeActiveNotification` on the main queue → `Task { @MainActor }` | — |
| Language switch | Main-thread button action → `AppModel.setLanguage` → `L10n.current` + `UserDefaults` + `NotificationCenter` → `AppDelegate.applyLanguageToAppKit()` (main queue) and SwiftUI rebuild via `.id(model.language)` | — |
| Slider auto-apply debounce | Main-actor `Task` | 430 ms; releasing the slider applies immediately |
| Visibility apply debounce | Main-actor `Task` | 140 ms default; 80 ms after an inventory scan changes blockers; 260/320 ms after workspace changes; 650 ms at launch |
| Inventory refresh debounce after a workspace change | Main-actor `Task` | 450 ms |

Staleness is handled with an `inventoryGeneration` counter: a scan that finishes after a newer one (or after trust was revoked) is dropped. A similar `generation` counter in `VisibilityService` makes sure a superseded assertion is invalidated rather than installed. The scan itself does no main-thread work. The AX scan, the relaunch waits and the preference writes inside `SpacingService.apply` run off the main actor. `HostPreferences` reads are cheap synchronous calls and happen where the value is needed (for example in `AppModel.applySpacing`). `MenuBarInventory.descriptors(from:)` reads `NSWorkspace.runningApplications` on the main thread, as that API requires.

## 4. Data model

### `MenuBarOwner` and `MenuBarInventorySnapshot` (`MenuBarInventory.swift`)

```swift
struct RunningAppDescriptor {
    let pid: pid_t
    let bundleID: String?
    let name: String
    let url: URL?
}

struct MenuBarOwner: Identifiable, Hashable {
    let pid: pid_t
    let bundleID: String?
    let name: String
    let appURL: URL?
    let itemCount: Int          // readable children; 0 for unreadable apps
    let isReadable: Bool        // false = Accessibility refused or timed out twice
    let runsOutsideApplicationsFolder: Bool
    let isSystemOwner: Bool     // bundle ID starts with "com.apple."
    var id: String { bundleID ?? "pid-\(pid)" }
}

struct MenuBarInventorySnapshot {
    let owners: [MenuBarOwner]           // readable apps with >= 1 menu bar item (incl. system)
    let unreadableApps: [MenuBarOwner]   // AX-refused / timed-out apps (with a bundle ID)
    let unnameableItemCount: Int         // items owned by processes without a bundle ID
    let unnameableProcessNames: [String]
    let scannedAt: Date
    let scannedAppCount: Int
}
```

Derived values: `thirdPartyOwners` = owners that are not system owners and have a bundle ID; `systemOwners`; `thirdPartyVisibleItemCount` = sum of `itemCount` over `thirdPartyOwners`; `thirdPartyAppCount` = distinct bundle IDs among `thirdPartyOwners` (one app may be backed by more than one process).

### `MenuBarApp` (`MenuBarAppDetector.swift`)

The UI-facing candidate: `bundleID`, `name`, `icon`, `isRunning`, `iconCount` (from the inventory or the known-count cache; 0 means "unknown"), `isOutsideApplications`. Identity and hashing use `bundleID` only.

### Derived state in `AppModel`

- `language: AppLanguage` (`@Published`) and `currentTab: AppTab` — interface language and selected sidebar page; see [Localization](#11-localization).
- `hiddenCount` = `hiddenSystemIDs.count + hiddenSystemBundles.count + hiddenAppBundles.count`; `isHidingActive` = `hiddenCount > 0`. The count reflects selected entries, not icons.
- `isVisibilityBlocked` — true when `visibilityPhase` is `.failed` (blockers, unavailable API or an activation error).
- `inventorySummaryText` — `已识别 <thirdPartyAppCount> 个应用 · <thirdPartyVisibleItemCount> 个菜单栏图标` (localised via `tf`), only when trusted and a snapshot exists.
- `pendingSpacingChange` — rounded slider values differ from the last applied values. `spacingSummaryText` is derived from `spacingPhase` and the structured `SpacingApplyNote`, not from a stored string (see [Localization](#11-localization)).
- `spacingParticipantCandidates` / `participatingApps` / `spacingRestartBundleIDs` — see [Spacing](#6-spacing).

## 5. Inventory pipeline

`MenuBarInventory` is the 1.1.0 replacement for a fixed list of "known menu bar apps".

### 5.1 Descriptors

`descriptors(from:ownPID:)` runs on the main thread over `NSWorkspace.shared.runningApplications` and:

- skips the app's own PID and any non-positive PID;
- skips XPC services and extensions: bundle paths ending in `.xpc`, `.appex`, `.service`, or containing `/XPCServices/`, `/Contents/PlugIns/` or `/Contents/Frameworks/`;
- resolves symlinks for the path test;
- derives a display name from `localizedName`, the bundle file name, the bundle ID, or `PID <pid>`.

### 5.2 Scan and per-app read

`scan(descriptors:)` is called on a background queue. It uses `DispatchQueue.concurrentPerform` over the descriptors, writes each result into a preallocated array under an `NSLock`, and then classifies the results on the calling (background) thread.

For each app, `readApp` runs `readBar` with a 0.15 s AX messaging timeout. If that returns `.timedOut` or `.refused`, it retries once with a 0.5 s timeout; a second failure makes the app `.unreadable`. A readable app with zero items is dropped (`.none`).

`readBar(appElement, timeout:)`:

1. `AXUIElementCreateApplication(pid)`; `AXUIElementSetMessagingTimeout(appElement, timeout)`.
2. `AXUIElementCopyAttributeValue(appElement, "AXExtrasMenuBar", &value)`.
   - `.cannotComplete` → `.timedOut`.
   - failure or no value → read `AXUIElementCopyAttributeNames`:
     - `.cannotComplete` → `.timedOut`;
     - success and the list does **not** contain `kAXRoleAttribute` → `.refused` (apps such as Little Snitch refuse Accessibility entirely and expose no role);
     - otherwise → `.none` (an accessible app that simply has no extras menu bar).
   - success → verify the value is an `AXUIElement` (type check; otherwise `.none`), then read `kAXChildrenAttribute` of the bar:
     - `.cannotComplete` → `.timedOut`;
     - success with an `[AXUIElement]` → `.items(children.count)`;
     - anything else → `.none`.

This distinguishes "no menu bar", "refused/timed out" and "has N items" without reading anything but the menu bar structure.

### 5.3 Classification

For each descriptor with a result:

| Read result | Bundle ID? | Outcome |
| --- | --- | --- |
| `.items(n)` with `n > 0` | yes | `owners` entry (`itemCount = n`, `isReadable = true`) |
| `.items(n)` with `n > 0` | no | `unnameableItemCount += n`, process name recorded |
| `.none` (0 items, readable) | any | ignored |
| `.unreadable` | yes | `unreadableApps` entry (`itemCount = 0`, `isReadable = false`) |
| `.unreadable` | no | ignored (cannot be allow-listed and does not help the UI) |

`isSystemOwner` is `bundleID.hasPrefix("com.apple.")`. `runsOutsideApplicationsFolder` comes from `isOutsideApplications(url)`.

Owners are sorted third-party first, then by localized name; unreadable apps are sorted by name.

### 5.4 "Outside Applications"

`isOutsideApplications(url)` resolves symlinks and treats a path as inside only if it begins with one of:

```
/Applications/   /System/   /usr/   /Library/Apple/
```

Everything else — `~/Applications`, `~/Library/Application Support/...`, `/opt/...`, a Downloads folder, a mounted volume — is "outside". A missing/empty URL is treated as inside (unknown). This mirrors the locations the macOS 27 visibility restriction keeps visible; see [Visibility](#7-visibility). The same helper is used for candidates, for owners/unreadable apps and for `SpacingService`'s respawn grace (300 ms inside, 1.4 s outside).

### 5.5 Applying a scan in `AppModel.refreshInventory()`

1. Build descriptors on the main thread; bump `inventoryGeneration`; set `inventoryScanning = true`; dispatch `scan` on the global user-initiated queue.
2. Back on the main thread, drop the result if the generation no longer matches.
3. Store the snapshot; set `inventoryScanning = false`.
4. `knownMenuBarBundles`:
   - insert every third-party owner's bundle ID (system owners are never added);
   - **prune** only if `snapshot.owners` is non-empty (a scan with no owners at all is more likely unavailable than a real empty Mac): remove a known bundle if it is currently running, not an owner, not in `unreadableApps`, not hidden and not pinned. Non-running known bundles are kept so an app that is momentarily absent while relaunching does not drop out.
   - persist if the set changed.
5. `knownItemCounts`: for every non-system owner, sum `itemCount` over `thirdPartyOwners` with the same bundle ID and store it; persist the dictionary.
6. Rebuild candidates (`refreshCandidates()`), then compute `visibilityBlockers()`.
7. If hiding is active and the blocker list differs from the one stored at the last apply, schedule another visibility apply in 80 ms.

An empty snapshot does not prune anything. A scan that finds only system owners still counts as non-empty for the pruning rule.

### 5.6 Refresh triggers

- At launch (`start()`), immediately when trusted.
- 450 ms after any app launch or termination (when trusted).
- When the 1.5 s timer observes trust being granted.
- `refreshCandidates()` is also called when the picker opens and after adding an app from the picker; `refreshInventory()` is not, so picker interactions alone do not rescan.

## 6. Spacing

### 6.1 Preferences and range

`HostPreferences` reads and writes the per-host global domain using `CFPreferences` with `kCFPreferencesAnyApplication`, `kCFPreferencesCurrentUser`, `kCFPreferencesCurrentHost`:

- `NSStatusItemSpacing`
- `NSStatusItemSelectionPadding`

These are the same keys as `defaults -currentHost write -globalDomain …`. Both supported ranges are `0...16` (`SpacingService.spacingRange`, `paddingRange`). `readCurrent()` clamps the stored value (or the fallback constant 16 when a key was never written) into that range. `SpacingService.write` clamps before writing. A slider value is rounded and clamped in `AppModel.setSpacing` / `setPadding`.

**Healing.** At launch, if the raw host value is below 0 or above 16, the clamped effective value is written back. Stored `initialSpacing` / `initialPadding` are also clamped (and written back if they changed). This removes leftover negative values from 1.0.0.

**Initial values.** On the first launch that has no `initialSpacing` / `initialPadding`, the clamped current host values are stored as the "initial" values. The Reset button (`恢复初始值`) goes back to those, not to a hard-coded 0.

**Live preview.** The preview strip's gap is computed as `6 + spacing * 0.95 + padding * 0.42` points; it is only a visual approximation and is never used to compute the real layout.

### 6.2 Applying

`AppModel.applySpacing(force:)`. The result messages below are shown as Chinese source text; `SpacingApplyNote` and `SpacingPhase.failed(Int)` are rendered in the current interface language through `t`/`tf`, so a completed apply's status re-renders after a language switch.

- target = rounded `spacing` / `padding`. If not forced and the targets already equal `appliedSpacing/appliedPadding` **and** the host preferences already equal the targets, it does nothing (`当前间距已生效`).
- An `applyInFlight` flag prevents overlapping applies. While in flight, `spacingPhase == .applying`; the target bundle list is snapshotted before the async call.
- It awaits `SpacingService.apply(spacing:padding:restartBundles:)`, then sets `appliedSpacing/appliedPadding` to the target **even if some restarts failed** (the preference was written).
- On success with no failures: `已应用到 N 个应用 · 用时 X 秒`; if nothing was restarted, either `已保存设置 · 当前没有需要重启的菜单栏应用` or, when every target was skipped, `已保存设置，应用下次启动时生效`.
- On failures: phase `.failed(Int)` (rendered as `已写入设置，但 N 个应用未能自动重启`), note `可手动重新打开这些应用，或在下次调节时重试` (`SpacingApplyNote.manualRetry`).
- If the slider moved while the apply was in flight, a new apply is scheduled (auto) or the phase returns to `.idle` (manual).

Triggers: `setSpacing` / `setPadding` schedule a 430 ms debounce when `autoApply` is on; releasing a slider calls `endSliderEditing()` and applies immediately (if `autoApply`); `applySpacingNow()` forces an apply; toggling auto-apply on with a pending change applies immediately; `resetSpacingToInitial()` sets the initial values and applies when auto-apply is on. With auto-apply off, a pending change is shown as such and only **立即应用** applies it.

### 6.3 Who is restarted

```swift
spacingEligibleBundleIDs = knownMenuBarBundles
                         ∪ inventory.thirdPartyOwners.bundleIDs   // when trusted and a snapshot exists
                         ∪ hiddenAppBundles

spacingParticipantCandidates = runningCandidates ∩ eligible
participatingApps            = same, minus spacingExcludedBundles
spacingRestartBundleIDs      = participatingApps.map(\.bundleID)
```

- In full mode the eligible set is effectively the live third-party owners plus the known bundle cache and hidden apps. In fallback mode `refreshCandidates()` merges the fallback bundle IDs into `knownMenuBarBundles`, so the heuristic guess is what gets restarted (including possible non-owners such as Mos).
- Apps added through the picker are pinned and shown as candidates, but are only spacing-eligible if they are a known owner or are hidden; the picker exists primarily for hiding.
- A hidden app is kept eligible so a spacing change still reaches it while its items are absent from the inventory.
- The chips in `SpacingPage` list `spacingParticipantCandidates`; clicking one toggles `spacingExcludedBundles`, persisted across launches.
- Apple system items are not third-party owners and are never participants. Weather (`com.apple.weather.menu`) and the input menu (`com.apple.TextInputMenuAgent`) are system-managed and never appear in this list, so they are never restarted. No app is restarted once per icon because candidates are keyed by bundle ID.

### 6.4 Restart semantics (`SpacingService`)

`apply` first writes the two preferences. It then resolves each unique restart bundle ID against the currently running apps (`!isTerminated`, with a bundle URL); a bundle that is not running is recorded in `skipped` and dropped. If no targets remain, it returns immediately. Otherwise a `TaskGroup` runs `restartApp` for every target in parallel.

`restartApp(bundleID:oldPID:appURL:)`:

1. `kill(oldPID, SIGTERM)`; wait up to 2.0 s until the PID is no longer alive (`NSRunningApplication` or `kill(pid, 0)`).
2. If still alive → `SIGKILL`; wait up to 1.2 s. If still alive → failure.
3. Sleep 180 ms to let the menu bar release the old status items.
4. **Respawn grace.** Wait for a *new* instance with the same bundle ID and a different PID: up to 1.4 s if the app is outside `/Applications`, or up to 300 ms if it is in `/Applications`. If one appears (launchd or a parent app respawned it — for example a login-item agent or an app with a `KeepAlive` agent), sleep 700 ms and report success without calling `open`, so a duplicate copy is not started.
5. Otherwise launch with `open -g -a <resolved app path>` (12 s timeout); if that returns non-zero, try `open -g -b <bundleID>`. The exit status is only a fallback signal; success is decided by the next step.
6. Wait up to 10.0 s for a new non-terminated instance with the same bundle ID and a different PID. If one appears, sleep a further 700 ms so the app can recreate all of its status items, then report success.

`SpacingService.apply` returns `restarted`, `failed`, `skipped` and a duration. `AppModel` reports the counts as described above; a failed app was terminated but could not be relaunched, and can be opened manually. Note that a restart is a real termination and relaunch: unsaved state in a menu bar app can be affected, which is why per-app exclusion and manual mode exist.

Timing observed on the test machine: the 0→16 sweep (run before the 300 ms in-Applications grace was added) took about 1.1 s per step for 3 apps; the final 1.1.0 build, with the grace window in place, measured about 1.5 s for 4 participating apps. These are observations, not guarantees; a slow or hung app can extend an apply up to the per-app waits above.

### 6.5 Why the range starts at 0 (negative-spacing research)

The 1.0.0 slider offered −8…+16 pt. Testing with real apps showed −8 and 0 were pixel-identical. A controlled probe app (five colored dots created as `NSStatusItem`s) measured the center distance between dots in screenshots:

| Status item kind | −8 pt | 0 pt | +4 pt |
| --- | --- | --- | --- |
| `NSStatusItem.squareLength` + image only (fixed width) | 28 px | 44 px | 52 px |
| `NSStatusItem.variableLength` + text (what real apps use) | **92 px** | **92 px** | 100 px |

Fixed-width image-only items respond linearly from −20 to +32 pt (center distance = 22 pt + setting; 2 px per point on the Retina capture). Variable-length items clamp the effective spacing at 0. Real menu bar apps use variable-length items, so negative positions were removed in 1.0.1. The full procedure and evidence are in [TESTING.md](TESTING.md#2-negative-spacing-investigation).

### 6.6 Overflow

Larger spacing can exceed the space available between the menu bar's left region and the system items. macOS then folds icons behind a `≪` indicator. In a 0→16 sweep on the test machine (~14 visible icons), 0–6 pt kept every icon visible and 7 pt and above folded icons, while the measured layout still changed every step. The threshold depends on the number and width of icons and the notch/display; the UI explains this and the README presents the test numbers as data for one machine, not a guarantee.

## 7. Visibility

### 7.1 Mechanism

macOS 27 exposes a menu bar visibility restriction through `MenuBarClientCore.framework` — the mechanism behind assessment (exam lockdown) mode. Two private classes are used:

- `MBAssessmentModeConfiguration` — `initWithAllowedSystemItems:allowedBundleIdentifiers:`
- `MBAssessmentModeAssertion` — `activateWithConfiguration:completionHandler:` and `invalidate`

`VisibilityShim.m` locates the framework at `/System/Library/PrivateFrameworks/MenuBarClientCore.framework/MenuBarClientCore`, `dlopen`s it once with `RTLD_NOW | RTLD_LOCAL`, looks up the classes with `NSClassFromString`, and verifies the selectors respond before reporting `MBSVisibilityIsAvailable() == YES`. The classes and selectors are resolved at runtime, so a macOS release that changes or removes them makes `isAvailable` false instead of preventing launch. Activation uses `objc_msgSend` casts, copies both arrays (both must be `NSArray`s; the framework indexes into them), and wraps calls in `@try/@catch` so an Objective-C exception is converted to an error. Completion handlers are dispatched to the main queue. Invalidation is guarded by `respondsToSelector:` and also wrapped in `@try/@catch`.

The shim exists as Objective-C because passing a Swift closure as `@convention(block)` directly to a dynamically looked-up IMP made the runtime abort with `closure argument passed as @noescape to Objective-C has escaped`. The Objective-C block bridge avoids that.

`VisibilityService` owns at most one active assertion. `apply(...)` bumps a `generation`, reports `.applying`, calls `MBSVisibilityActivate`, and ignores a completion whose generation is stale (invalidating the returned assertion instead). On success it invalidates the old assertion and stores the new one. `invalidate()` bumps the generation, invalidates the stored assertion and reports `.off`.

Because the assertion is held only by the running process, quitting MenuBar Studio (or a crash) releases the restriction. That is why hiding does not survive a quit and why there is no helper process.

### 7.2 Allow-list computation (`AppModel.applyVisibilityNow`)

After checking blockers:

- **System items:** every integer in `0..<64` except `hiddenSystemIDs`. The 9 user-selectable items are IDs 0–8 (`MBSystemItemIdentifier`): 0 battery, 1 Bluetooth, 2 clock, 3 display, 4 keyboard, 5 sound, 6 Wi‑Fi, 7 screen mirroring, 8 Control Center. Allowing the whole 0–63 range avoids accidentally hiding system items the app does not know about.
- **Bundle IDs:** the union of
  - every running application's non-empty bundle identifier,
  - the app's own bundle (`com.zta.MenuBarStudio`, or `Bundle.main.bundleIdentifier`),
  - `pinnedAppBundles` (added via the picker),
  - every current candidate's bundle ID,
  - all four `SystemExtra` bundle IDs: `com.apple.weather.menu`, `com.apple.TextInputMenuAgent`, `com.apple.controlcenter`, `com.apple.systemuiserver`,
  - explicitly: `com.apple.controlcenter`, `com.apple.systemuiserver`, `com.apple.weather.menu`, `com.apple.TextInputMenuAgent`;
  - then subtract `hiddenSystemBundles ∪ hiddenAppBundles`, then insert the app's own bundle again.

So the hidden sets are removed from an otherwise generous allow-list of "everything that might legitimately be in the menu bar right now". The app's own bundle is always in the list. Hiding is therefore expressed per bundle (per app) or as one of the numeric system items — there is no per-icon hiding. A selected entry can hide more than one icon (an app with several items, or a system extra bundle such as "other Control Center items").

If nothing is hidden, the app calls `invalidate()`, clears `lastVisibilityBlockers` and reports `.off`. If the private framework is unavailable it reports `.failed("当前 macOS 版本不支持菜单栏可见性接口（需要 macOS 27）")`; spacing and the rest of the UI keep working.

### 7.3 Safety blockers

`visibilityBlockers()` recomputes the reasons hiding cannot be activated safely, in this order:

1. **Own app outside `/Applications`** (always checked, trusted or not): `MenuBarInventory.isOutsideApplications(Bundle.main.bundleURL)`. While the restriction is active macOS would hide the app's own menu bar icon too.
2. If Accessibility is trusted **and** a snapshot exists:
   - **Unnameable items** — `snapshot.unnameableItemCount > 0`: items owned by processes without a bundle ID cannot be named in a bundle allow-list and would be hidden. The first three process names are included.
   - **Visible outside apps** — readable third-party owners that are not in `hiddenSystemBundles ∪ hiddenAppBundles` and run outside the allowed prefixes. macOS 27 hides these even when allow-listed.
   - **Unreadable outside apps** — entries in `unreadableApps` that are not system apps, have a bundle ID, are not marked hidden, and run outside the allowed prefixes.
3. (Without Accessibility, or before the first snapshot, only blocker 1 runs. The untrusted fallback cannot detect blockers 2–4.)

User-facing messages (shown in the error row under the status banner and stored in the failed phase) are localised: they are built with `tf(...)` in the current language (`t("菜单栏工坊")` for the app name, `language.listSeparator` for name lists) and the Chinese source text is shown below. `VisibilityService` error strings are mapped through `L10n.t`; when hiding is active, `setLanguage` re-runs `applyVisibilityNow` so the blocked state is recomputed in the new language.

- Own app: `「菜单栏工坊」当前不在 Applications 文件夹中。隐藏生效时 macOS 会把应用自己的菜单栏图标也一起隐藏，请先把它移到「应用程序」文件夹并重新打开。`
- Unnameable: `发现 N 个无法识别所属应用的菜单栏图标（A、B、C）。它们无法被允许保留，为避免误隐藏，已暂停隐藏；退出这些进程后会自动重试。`
- Outside apps: `这些应用不在 Applications 文件夹中：A、B。macOS 在隐藏生效时会强制隐藏它们。请把它们移到「应用程序」后重新打开，或先将它们设为隐藏。`
- Unreadable outside apps: `无法读取这些应用的菜单栏内容，且它们不在 Applications 文件夹中：A、B。为避免误隐藏，已暂停隐藏；请退出它们或授予其辅助功能访问后重试。`

When blockers exist, `applyVisibilityNow` calls `visibility.invalidate()` and sets the phase to `.failed(blockers.joined(separator: "\n"))` using the localised blocker strings. All icons stay visible; any assertion from an earlier configuration is released. If a visible outside app is itself marked hidden (or the user quits it, moves it into `/Applications` and reopens it, or grants Accessibility so an unreadable app can be read), the blocker list changes and hiding is retried. Apps outside `/Applications` that the user deliberately marks hidden are *not* blockers — they are removed from the allow-list on purpose.

UI consequences of a blocked state: the hide page pill reads `N 项待生效`; the header banner reads `隐藏暂未生效 · N 项待处理` with `当前所有图标仍然可见。请先处理下方提示；处理完成后会自动重试隐藏。`; the sidebar shows `隐藏未生效`; the About status shows `暂未生效`.

### 7.4 When hiding is (re)evaluated

- Toggling a system item, system extra, app, or adding an app from the picker → `persistAll()` and `scheduleVisibilityApply()` (140 ms). `applyVisibilityNow` recomputes the allow-list and blockers from current state.
- Switching the interface language while hiding is active → `setLanguage` calls `applyVisibilityNow()` immediately, so blocker messages and any failed state are regenerated in the new language.
- `全部显示` (`revealAll`) cancels pending applies, clears all three hidden sets, persists them and calls `applyVisibilityNow()` immediately → `invalidate()`.
- Launch with saved hidden entries → apply 650 ms after start.
- App launch/terminate → apply 260 ms later untrusted, or 320 ms later plus an inventory scan in 450 ms when trusted. Because the apply at 320 ms may run before the scan at 450 ms finishes, a scan can discover a new blocker afterwards; when the blocker list changes, `refreshInventory` schedules another apply in 80 ms, which then pauses hiding.
- Permission revoked while hiding → inventory is dropped, candidates switch to fallback, and an apply is scheduled so the own-app placement check is still respected.
- Permission granted while hiding → inventory scan; changed blockers trigger re-apply.
- Blockers are **not** polled on a timer. Moving an app into `/Applications` without any other state change is not detected until something triggers a refresh (typically quitting/reopening the app, which fires workspace notifications, or switching hide selections). The reliable workflow is: quit the app, move it, reopen it.

### 7.5 Hiding side effects and limits

While the assertion is active, macOS treats the menu bar as restricted: clicking the clock's Notification Center and the microphone/camera indicators may be affected, and hiding the clock item removes the date and time. These are system behaviours of the same mechanism; quitting MenuBar Studio or pressing `全部显示` restores them. The app does not attempt to hide the menu bar itself or individual icons inside an app.

## 8. Accessibility permission

### 8.1 What macOS 27.3 changed, and what 1.1.1–1.2.1 fixed

On macOS 27.3, `AXIsProcessTrustedWithOptions(prompt: true)` no longer shows the old "Open System Settings / Deny" alert and no longer adds the app to the Accessibility list by itself. The system logs show `display=forceShow` → `phase=notEntitled` → `phase=recentlyDenied via=bundle`, but nothing visible happens. The permission list is **System Settings → Privacy & Security → System & App Protection Override** (Simplified Chinese: **系统与 App 保护覆盖**); the `Privacy_Accessibility` preference anchor opens it. There is no per-app switch: the user must click **+**, choose 菜单栏工坊 (from Recently Requested, or via Choose App… → Applications), and in the dialog choose **覆盖系统保护 / Override System Protections** — not **选择 Apps / Choose Apps**, which grants only limited access — then confirm the five warnings, allow the override, enter the Mac password and choose 修改设置. The app sees the new trust state within about 1–2 s, with no restart.

Three revisions followed this discovery:

- **1.1.1** replaced the old per-app-switch copy with the four-step manual flow, removed the separate `打开系统设置` button and made `重新检查` always report feedback. Its `beginGrantFlow()` still called `AXIsProcessTrustedWithOptions(prompt: true)` before opening the pane, however. On macOS 27.3 that call can block for ~8–10 s and open System Settings at the wrong (General) pane; cached state sometimes made it fast, so the 1.1.1 test passed while users saw the Spacing page's button appear dead (the Hide page worked once the call was warm). `重新检查` was also observed to work only when the app window was active — a first click on an inactive window may just activate it.
- **1.2.0** removes the prompt call from the click path entirely: `beginGrantFlow()` only opens the permission pane. The app no longer registers an Accessibility request, so it may not appear under Recently Requested on macOS 27.3; the card tells the user to choose **选择 App… → 应用程序 → 菜单栏工坊** when it is not listed. Direct opening was verified via the Accessibility action (`AXPress`) at about 1.7 s. **Real mouse clicks on the Spacing page were still intercepted in 1.2.0**, however — a separate hit-testing bug, not the prompt API — so the user-visible symptom was not fully fixed on that page until 1.2.1.
- **1.2.1** fixes the real-click failure. The decorative `MenuBarPreview` below the card on the Spacing page draws oversized blurred glow circles (320 / 280 / 220 px, blur 85–95) and a shadow. `.clipShape` clipped the drawing but not the hit-test area, which extended upward over the permission card and swallowed real clicks on both buttons. `MenuBarPreview` now has `.allowsHitTesting(false)`. Verified with real system input: a click on `重新检查` runs the action and shows the timestamped `尚未检测到授权（… 检查）` feedback; a click on `打开授权设置…` opens System Settings at `系统与 App 保护覆盖` in about 0.2 s (settings process present after ~165 ms) and shows the `已打开「系统与 App 保护覆盖」页面…` note. The Hide page (no preview) was unaffected; `AXPress` bypassed hit testing and worked even in 1.2.0, which is why automation missed it. Details in [§8.5](#85-click-delivery-decorative-hit-testing-first-click-and-sticky-feedback).

### 8.2 `AccessibilityPermission`

`Sources/Services/AccessibilityPermission.swift`:

- `isTrusted` → `AXIsProcessTrusted()`
- `settingsURL` → `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility`
- `openSettings()` → opens `settingsURL`
- `beginGrantFlow()` → calls `openSettings()` only. The file's doc comment records why the prompt API must not be called here (8–10 s block, wrong General pane, no visible prompt on 27.3).

The app never modifies TCC itself and never asks for an administrator password; the override is performed by the user in System Settings.

### 8.3 `AppModel` state and flow

Relevant published state:

- `accessibilityTrusted: Bool` — last observed `AXIsProcessTrusted()`.
- `accessibilityFeedback: AccessibilityFeedback` — an enum: `.none`, `.settingsOpened`, `.scanning`, `.grantedCheck(Date)`, `.notTrusted(Date)`, `.revoked`. The visible line is derived by `accessibilityFeedbackText` from this enum and the current `language`, so feedback produced before a language switch re-renders in the new language; `hasAccessibilityFeedback` gates its display. Not persisted.
- `lastAccessibilityCheck: Date?` — set by the two card actions and by the activation handler. Not persisted.

`AccessibilityCard` shows `accessibilityFeedbackText` when `hasAccessibilityFeedback` is true and shows a localised `正在扫描菜单栏…` spinner while `inventoryScanning` is true. Feedback timestamps use `HH:mm:ss` with the `zh_CN` locale.

The feedback strings quoted below are the `zh-Hans` source text; they are localised like all other UI text (see [Localization](#11-localization)).

Button actions:

- **打开授权设置…** → `beginAccessibilityGrantFlow()`: calls `AccessibilityPermission.beginGrantFlow()`, sets `lastAccessibilityCheck`, and sets `accessibilityFeedback = .settingsOpened`: `已打开「系统与 App 保护覆盖」页面。请按上方步骤点「+」添加「菜单栏工坊」，并选择「覆盖系统保护」；若列表里没有，点「选择 App…」从「应用程序」中选择。完成后回到本窗口，约 1–2 秒自动识别。`
- **重新检查** → `recheckAccessibility()`: never returns silently. It always sets `lastAccessibilityCheck` and one of the feedback states:
  - trusted and previously untrusted → `accessibilityTrusted = true`, `.scanning`, `refreshInventory()`, and a visibility re-apply if hiding is active;
  - trusted and already trusted → `.grantedCheck(Date())`, rendered as `已授权（HH:mm:ss 检查）。`, and `refreshInventory()`;
  - not trusted → resets inventory/candidates if trust was lost, and sets `.notTrusted(Date())`, rendered as `尚未检测到授权（HH:mm:ss 检查）。请在「隐私与安全性 → 系统与 App 保护覆盖」中点「+」添加「菜单栏工坊」，并在弹窗中选择「覆盖系统保护」；若误点了「选择 Apps」，请用「−」移除后重新添加。完成后会自动识别，也可再点「重新检查」。`

Automatic detection:

- A 1.5 s repeating `Timer` calls `checkAccessibilityStatus()`. It returns early when `isTrusted` equals `accessibilityTrusted`; when trust flips it updates `accessibilityTrusted` and feedback (`.scanning` on grant, `.revoked` on loss), refreshes the inventory or resets to fallback, and schedules a visibility re-apply if hiding is active. `.revoked` renders as `授权已失效；已回到推测模式。需要重新授权时请点「打开授权设置…」。`
- `start()` also installs an observer for `NSApplication.didBecomeActiveNotification` → `handleAppBecameActive()`. When the user returns from System Settings this calls `checkAccessibilityStatus()`; if trust is still false and a check has happened before (`lastAccessibilityCheck != nil`), it normally refreshes `lastAccessibilityCheck` and sets `.notTrusted(Date())`. **Exception (1.2.1):** when the current feedback is `.settingsOpened` and the last check is less than 1.2 s old, the activation is assumed to come from the same click that opened Settings, so the “page opened” note is kept; a later return produces the fresh `.notTrusted` result. If the app is trusted but the inventory is missing and not currently scanning, it refreshes the inventory. This is what makes returning to the window visibly update the line.
- `shutdown()` removes the activation observer along with the workspace observers.

`resetInventoryForUntrusted()` is shared by the timer, the re-check button and the activation handler: bump `inventoryGeneration`, cancel a pending inventory task, set `inventory = nil`, `inventoryScanning = false`, rebuild fallback candidates, and schedule a visibility apply if hiding is active (only the own-location blocker can run then).

`Info.plist` contains `NSAccessibilityUsageDescription` explaining the read-only use of `AXExtrasMenuBar`; the first-run card explains the same. The permission is not required to launch, and revoking it does not crash the app. The About page shows the localised `辅助功能 已授权 / 未授权 / 扫描中…` status and its 权限与隐私 row mentions the manual add + override flow.

Because builds are ad-hoc signed, the grant is tied to the signed binary: rebuilding from source or replacing the app with a new release can make macOS treat it as a new app and the grant may no longer apply. Remove a stale entry with **−** and add the new build again with **+** and **覆盖系统保护**.

### 8.4 Untested path

The 1.1.1 permission UI flow (pane opening, activation refresh, prompt-suppression logs), the 1.2.0 prompt-API removal (direct pane opening via the Accessibility action `AXPress` at ~1.7 s) and the 1.2.1 real-mouse click fix (a real click opens the correct pane in ~0.2 s and shows the sticky `已打开…` note) were verified live on macOS 27.3. The actual grant (**+**, **覆盖系统保护**, five warnings, password) and the live `AXExtrasMenuBar` inventory were **not** exercised: granting requires the user's password and confirmation dialogs, and the permission remained ungranted during testing. The 1.2.1 real-click checks ran with the Spacing window active and key; the inactive-window first-click path (`FirstClickWindow`) was not separately automated. See [TESTING.md](TESTING.md#6-accessibility-inventory-path-what-is-and-is-not-verified) and [TESTING.md](TESTING.md#11-real-mouse-click-interception-v121-live).

### 8.5 Click delivery: decorative hit-testing, first click and sticky feedback

Three UI-level behaviours interact with the permission card and are easy to regress:

- **Decorative overflow must not hit-test.** `MenuBarPreview` (`Sources/Views/SpacingPage.swift`) is a visual mock of the menu bar and is purely decorative. Its background draws blurred glow circles larger than its frame plus a shadow; SwiftUI's `.clipShape` clips the drawing but **not** the hit-test area, which overflowed upward over the permission card in 1.2.0 and swallowed real clicks on both buttons. The view is applied with `.allowsHitTesting(false)`. Any new decorative layer with oversized glows/shadows or overlays near controls must do the same. `AXPress`, keyboard activation and the Hide page (no preview) do not exercise this path, so UI checks must include **real mouse clicks** at the button centre on the Spacing page.
- **First click on an inactive window.** SwiftUI controls can decline the mouse-down that merely activates a window. `FirstClickWindow` (in `Sources/AppDelegate.swift`) subclasses `NSWindow`: in `sendEvent(_:)`, if the event is a `leftMouseDown` and `NSApp.isActive` is false, it activates the app (`activate(ignoringOtherApps: true)`) and calls `makeKey()` before calling `super.sendEvent(event)`, so the same click can press the button. Normal hit testing is unchanged. This path was code-reviewed; the automated real-click checks ran with the Spacing window already active and key.
- **Sticky "page opened" feedback.** Clicking `打开授权设置…` makes the window resign key; the resulting `didBecomeActive` would normally replace the `.settingsOpened` note with `.notTrusted`. In `handleAppBecameActive()`, if `accessibilityFeedback == .settingsOpened` and `lastAccessibilityCheck` is less than 1.2 s old, the activation is ignored and the note stays. After that window, or on any later return, the fresh `.notTrusted` result is shown. This only changes feedback display; `accessibilityTrusted`, the inventory and `lastAccessibilityCheck` are unchanged.

## 9. Persistence

### App preferences — `UserDefaults.standard`, bundle `com.zta.MenuBarStudio`

| Key | Type | Written by | Meaning |
| --- | --- | --- | --- |
| `initialSpacing` | Int | `start()` (first run; also clamped) | Baseline for `恢复初始值` |
| `initialPadding` | Int | `start()` | Baseline for `恢复初始值` |
| `autoApply` | Bool | toggle; `persistAll()` | Auto-apply spacing (default true) |
| `hiddenSystemIDs` | [Int] | hide toggles; `revealAll` | Hidden numeric system items (0–8) |
| `hiddenSystemBundles` | [String] | hide toggles; `revealAll` | Hidden system component bundles |
| `hiddenAppBundles` | [String] | hide toggles; picker; `revealAll` | Hidden app bundle IDs |
| `pinnedAppBundles` | [String] | picker (`addAppToHide`) | Apps added manually; kept in the candidate list and allow-list, never pruned |
| `spacingExcludedBundles` | [String] | chip toggles; `persistAll()` | Apps excluded from spacing restarts |
| `knownMenuBarBundles` | [String] | `refreshCandidates` (fallback), `refreshInventory` | Known menu bar owners/candidates for spacing and listing |
| `knownItemCounts` | [String: Int] | `refreshInventory` | Last known item count per bundle |
| `appLanguage` | String | `setLanguage(_:)` (`init` reads it) | Interface language raw value: `zh-Hans`, `en`, `ja`, `ko` or `ru`. Absent or invalid → first supported macOS preferred language, else `zh-Hans` |

AppKit also stores the main window frame via `setFrameAutosaveName("MenuBarStudio.MainWindow.v3")`. No menu bar item titles, inventory snapshots or accessibility tree content are persisted; the unnameable process names exist only in the in-memory snapshot. `L10n.current` is derived from `appLanguage` at launch; permission feedback, the last check time and the spacing apply note are in-memory state only.

### Host preferences — ByHost global domain (`HostPreferences`)

| Key | Range | Meaning |
| --- | --- | --- |
| `NSStatusItemSpacing` | 0…16 | Icon spacing written by the slider |
| `NSStatusItemSelectionPadding` | 0…16 | Selection/hover padding written by the second slider |

These are global for the current user on this Mac, not scoped to the app bundle. Resetting them (see [TROUBLESHOOTING.md](TROUBLESHOOTING.md#restore-defaults-and-uninstall)) affects the values the app will read on next launch; running apps only adopt them when relaunched.

## 10. File map

```
Sources/
├── main.swift                    NSApplication bootstrap; creates AppDelegate on the main actor
├── AppDelegate.swift             FirstClickWindow (NSWindow subclass), main menu, NSWindow + NSHostingView, NSStatusItem, AppKit language refresh
├── Localization/
│   └── Localization.swift        AppLanguage, L10n JSON loader/fallback, t/f, String.localized, language notification
├── Models/
│   ├── AppModel.swift            state, actions, language, inventory refresh, blockers, persistence
│   └── SystemItem.swift          SystemItem.all (9 IDs) and SystemExtra.all (4 bundles)
├── Services/
│   ├── AccessibilityPermission.swift   AX trust + permission-pane URL; opens the pane directly (no prompt API)
│   ├── HostPreferences.swift           CFPreferences get/set/remove for the host keys
│   ├── MenuBarInventory.swift          descriptors, scan, AX reads, outside-Applications check
│   ├── MenuBarAppDetector.swift        fallback heuristic, candidateApps, otherRunningApps
│   ├── SpacingService.swift            spacing ranges, write, parallel relaunch with grace/settle
│   ├── VisibilityService.swift         assertion lifecycle + state callback
│   ├── VisibilityShim.h / .m           private framework dlopen/objc_msgSend bridge
│   └── Shell.swift                     timed Process helper used for /usr/bin/open
└── Views/
    ├── RootView.swift             top bar with the language switcher, sidebar, page switching, status card
    ├── LanguageSwitcher.swift     the only language control: top-right five-language segmented switcher
    ├── SpacingPage.swift          preview (non-hit-testing), sliders, apply card, participant chips
    ├── HidePage.swift             system/extras/apps grids, picker sheet, banners, error rows
    ├── AccessibilityCard.swift    first-run Accessibility permission card
    ├── AboutPage.swift            version, features, how-it-works, live status
    ├── Components.swift           shared cards, sliders, toggles, badges
    └── Theme.swift                colors, gradients, fonts
Resources/
├── Info.plist                    bundle metadata
├── Icon/                         AppIcon.icns, 1024/512 PNGs, iconset
└── Localization/                 zh-Hans.json, en.json, ja.json, ko.json, ru.json (210 keys each)
```

The status item uses the SF Symbol `slider.horizontal.3`. Left-click toggles the window; right-click opens a menu with "Open", "Restore hidden icons (N)" (only while hiding is active) and "Quit". The app uses the `.regular` activation policy, so it also appears in the Dock and app switcher while running; closing the window leaves it running in the menu bar.

### Build notes

- `Scripts/build.sh` compiles the Objective-C shim with `clang -fobjc-arc -O2`, then all `Sources/**/*.swift` in sorted order with `swiftc -swift-version 5 -O -target arm64-apple-macos27.0 -import-objc-header Sources/Services/VisibilityShim.h`, links the object file, copies `Resources/Info.plist`, icon assets and `Resources/Localization/` (to `Contents/Resources/Localization`), and runs `codesign --force --deep --sign - --timestamp=none`.
- The project is in Swift 5 language mode; `AppModel` is marked `@MainActor` and uses `ObservableObject` / `@Published` (Combine). SwiftUI's `@State` is a macro in this SDK and its plugin is not shipped with the Command Line Tools, so views store the underlying `State` wrapper explicitly (`private var _x = State<...>(wrappedValue: ...)`) instead of using the `@State` attribute. New code should follow that pattern.
- **Localization resources.** `Resources/Localization/*.json` are copied into the bundle by `build.sh`; if the directory is missing the app still runs and falls back to keys. `Scripts/check_localization.py` (Python 3 standard library) validates key parity, placeholders, empty values and stray `%`; every en/ko/ru value must contain no Han characters or CJK punctuation, and ja values must not contain listed Chinese system labels or notes. Run it after editing a UI string or a translation.
- The app is not sandboxed (the hiding mechanism and cross-app AX access would not work in a sandbox) and requests no TCC permissions other than Accessibility. It has no entitlements file.

## 11. Localization

### 11.1 Languages, default and persistence

`AppLanguage` (`Sources/Localization/Localization.swift`) has five cases; the raw value is the JSON file name and the persisted value:

| Case | Raw value | Native name | App name in the UI |
| --- | --- | --- | --- |
| `zhHans` | `zh-Hans` | 简体中文 | 菜单栏工坊 |
| `en` | `en` | English | MenuBar Studio |
| `ja` | `ja` | 日本語 | メニューバー工房 |
| `ko` | `ko` | 한국어 | 메뉴바 스튜디오 |
| `ru` | `ru` | Русский | MenuBar Studio |

- `nativeName` is never translated — a language picker shows each language in its own script. The app title uses the localised `菜单栏工坊` key (hence `メニューバー工房` / `메뉴바 스튜디오`); the small subtitle under the brand stays `MenuBar Studio`.
- Other helpers: `englishName`, `tileLabel` (`中`/`EN`/`あ`/`한`/`РУ`), `localeIdentifier` (`zh_CN`, `en_US`, …) and `listSeparator` (`、` for zh/ja, `, ` otherwise, used when joining app names in blocker messages).
- **Default:** `defaultLanguage()` walks `Locale.preferredLanguages` and returns the first supported language (`zh*` → `.zhHans`, `en*`, `ja*`, `ko*`, `ru*`); if none matches it returns `.zhHans`.
- **Persistence:** `AppModel.init` reads `UserDefaults.standard.string(forKey: "appLanguage")`; a valid raw value wins, otherwise the default is used. `setLanguage(_:)` writes the raw value back. The choice survives relaunch.

### 11.2 Runtime tables and fallback

- Translations are five JSON files in `Resources/Localization/`: `zh-Hans.json`, `en.json`, `ja.json`, `ko.json`, `ru.json` — **210 keys each**, keyed by the *original Simplified Chinese UI string* (e.g. `"隐藏图标"` → `"Hide Icons"`). `zh-Hans.json` maps the keys to the Chinese source text. Since 1.2.2 the four non-Chinese tables are fully target-language: no Chinese labels, notes or parentheses remain in `en`, `ja`, `ko` or `ru`.
- `Scripts/build.sh` copies the directory into `Contents/Resources/Localization`; `L10n.loadIfNeeded()` loads all tables from `Bundle.main` lazily, once. Missing files or invalid JSON leave that language without a table.
- `L10n.t(_:language:)` looks up the requested/current language, then `zh-Hans`, then returns the key itself, so a partially translated build never shows blank UI. `L10n.has` reports whether a key is known. `L10n.f` formats localised format strings with positional specifiers (`%1$d`, `%2$@`, …) and the language's locale so translations may reorder arguments. `String.localized` calls `L10n.t(self)`.
- Some keys became unused when the old language page was removed; they are kept in the tables (harmless). New UI strings must be added to all five tables.
- `Scripts/check_localization.py` validates key-set parity with `zh-Hans`, printf placeholder parity, non-empty values and no stray `%`; for every `en`, `ko` and `ru` value it rejects any Han character or CJK punctuation (U+3000–U+303F, U+FF00–U+FFEF); for `ja` values it rejects a list of Chinese system labels and notes (kanji, kana and Japanese punctuation are allowed; keys remain Chinese). It checks consistency, not translation quality.

### 11.3 Switching and re-rendering

- **Placement.** `RootView` puts `LanguageSwitcher` in a `topBar` above the page content inside the main window, so it is visible on Spacing, Hide and About. It is the only language-settings control: the sidebar (`管理` lists only 图标间距 and 隐藏图标; About and Quit are below), the app menu, the menu bar menu and every page contain no language entry or language page. `LanguageSwitcher` shows a globe, the localised `语言设置` label and all five native names as pills; the active pill uses the accent gradient; a click calls `model.setLanguage(_:)`. `.help` and accessibility labels are localised as well.
- `AppModel.language` is `@Published`; `RootView` applies `.id(model.language)` to the page content, so a language change rebuilds the whole page subtree, including views whose strings are produced with `"…".localized`. The sidebar and top bar re-render from the same published property.
- `setLanguage(_:)` (main thread, no restart): guard against a no-op; set `L10n.current` and `language`; write `appLanguage`; post `Notification.Name.appLanguageDidChange`; if hiding is active, call `applyVisibilityNow()` so blocker messages and any failed state are recomputed in the new language.
- **AppKit side.** `AppDelegate` observes `.appLanguageDidChange` and calls `applyLanguageToAppKit()`: it rebuilds the main menu (app menu and window menu) using `.localized`, sets the window title, and rebuilds the status item image description and tooltip. The menu bar right-click menu is built on demand from localised strings (`L10n.f` for the hidden-count item). No language item is added to any menu.
- `AppModel.currentTab` holds the selected sidebar page, so switching language does not leave the selected page. View-local state (e.g. the picker sheet) is reset when the page subtree is rebuilt by `.id`.

### 11.4 Dynamic state is language-independent

Instead of storing formatted strings, `AppModel` keeps structured state and derives text from the active language:

- `SpacingApplyNote` — `.hint`, `.current`, `.initial`, `.applying`, `.restarted(count:duration:)`, `.savedForNextLaunch`, `.savedNoApps`, `.manualRetry`; `applyNoteText` renders it via `t` / `tf`.
- `SpacingPhase` — `.idle`, `.applying`, `.applied`, `.failed(Int)` (number of apps that could not be relaunched); `spacingSummaryText` renders it in the current language.
- `AccessibilityFeedback` — `.none`, `.settingsOpened`, `.scanning`, `.grantedCheck(Date)`, `.notTrusted(Date)`, `.revoked`; `accessibilityFeedbackText` renders it (timestamps formatted in `zh_CN` `HH:mm:ss`).
- `visibilityBlockers()` builds localised strings with `tf(...)` and `language.listSeparator`; `applyVisibilityNow` sets the failed phase to the localised blocker list. `VisibilityService` reports error strings; `AppModel.init` maps `.failed(message)` through `L10n.t` (the 1.1.1 `t("…")` mapping is kept), and a language change re-evaluates hiding while it is active.
- `inventorySummaryText`, `spacingSummaryText`, count labels (`L10n.f`) and tile subtitles are computed in the views/`AppModel`, so the About page, sidebar badges, tiles and permission card all follow the current language.

### 11.5 Coverage, label policy and limits

- **Covered:** window title, sidebar, Spacing/Hide/About pages, system-item names and details, preview-strip sample text (`拼` → A / あ / 한 / РУ; `周三 02:56` → Wed 02:56 / 水 02:56 / 수 02:56 / Ср 02:56), permission card/steps/feedback, apply notes, blockers, About copy, app menu, window menu, menu bar status menu and tooltips.
- **System labels (1.2.2).** The macOS 27.3 System Settings names in the permission guide are the **real UI names of the selected language**, with **no Chinese labels, notes or parentheses** in `en`, `ja`, `ko` or `ru`. Examples: English `Privacy & Security → System & App Protection Override`, `Override System Protections`, `Recently Requested`, `Choose App…`; Japanese 「システムとアプリの保護の上書き」, 「システム保護を上書き」, 「最近の要求」, 「アプリを選択…」; Korean “시스템 및 앱 보호 기능 오버라이드”, “시스템 보호 기능 오버라이드”, “최근 요청”, “앱 선택…”; Russian «Обход защиты системы и приложений», «Обойти защиту системы», «Недавно запрошено», «Выбрать приложение…». Simplified Chinese keeps the Chinese labels, as the Chinese UI should. App-owned labels (打开授权设置…, 重新检查, 语言设置, …) are translated normally. The About page's 权限与隐私 paragraph is fully target-language in the four non-Chinese languages as well.
- **Where the macOS names come from.** Labels were taken from the installed macOS 27.3 `SecurityPrivacyExtension.appex/Contents/Resources/Localizable.loctable` — the real System Settings UI strings — and cross-checked against Apple's localized support article for each language ([en-us](https://support.apple.com/en-us/149699), [ja-jp](https://support.apple.com/ja-jp/149699), [ko-kr](https://support.apple.com/ko-kr/149699), [ru-ru](https://support.apple.com/ru-ru/149699)) and an [English MacWhisper walkthrough](https://docs.macwhisper.com/article/62-dictation-on-macos-273-allowing-macwhisper-in-system-app-protection-override). Technical tokens (`AXExtrasMenuBar`, `NSStatusItemSpacing`, `com.zta.MenuBarStudio`, …) are preserved.
- **Validation:** `python3 Scripts/check_localization.py`; at 1.2.2 all five tables pass with 210/210 keys. It checks key parity with `zh-Hans`, printf placeholder parity, non-empty values and no stray `%`; every `en`/`ko`/`ru` value must contain **zero** Han characters and **zero** CJK punctuation (U+3000–U+303F, U+FF00–U+FFEF); `ja` values must not contain a listed Chinese system label or note (kanji, kana and Japanese punctuation are allowed). It enforces the policy but does not judge translation quality.
- **Limits:** five languages only (no RTL, no other locales); translations are static JSON, not `.strings`/`NSLocalizedString`; macOS system dialogs remain in the system language. The 1.2.0 localisation verification switched all five languages and checked the pages listed in [TESTING.md](TESTING.md#101-language-switching-live); the 1.2.2 re-check verified the permission card's rendered text in all five languages (`en`/`ko`/`ru`: 0 Han / 0 CJK punctuation; `ja`: official Japanese labels) and captured the four-language montage, but did not re-inspect every page × language. Translation quality has not been reviewed by native speakers.

## 12. Known constraints and untested paths

- **Live Accessibility inventory is not end-to-end verified.** The build machine never granted Accessibility (on macOS 27.3, granting requires the user's Mac password and five confirmation dialogs; the permission remained ungranted; the earlier `tccutil reset` diagnosis did not help), so `MenuBarInventory.scan` against real apps, the 0.15/0.5 s timeout behaviour and the real unnameable/outside/unreadable detections were not exercised live. The 1.1.1 permission UI flow, the 1.2.0 prompt-API removal (direct opening via the Accessibility action, ~1.7 s), the 1.2.1 real-mouse click fix (real click → correct pane in ~0.2 s; sticky `已打开…` note) and the 1.2.2 permission-guide localisation (all five languages; rendered text for en/ko/ru has 0 Han/0 CJK punctuation; ja uses official Japanese labels) were verified live; the inactive-window first-click path (`FirstClickWindow`) was not separately automated. The aggregation and safety logic was exercised with a simulated snapshot (test-only build, not shipped); see [TESTING.md](TESTING.md#6-accessibility-inventory-path-what-is-and-is-not-verified) for the checklist to run once permission is granted. Everything else (fallback discovery, spacing apply/restart, hiding, restore, persistence) was tested live on macOS 27.3.
- **Hit-testing regressions are invisible to Accessibility automation.** `AXPress` and keyboard activation bypass hit testing and the Hide page has no decorative preview, so 1.2.0's automated checks passed while real clicks on the Spacing card failed. Keep decorative overflow non-hit-testing (`.allowsHitTesting(false)`), and verify permission-card buttons with real mouse clicks on the Spacing page, not only assistive actions.
- **One machine.** Results such as the overflow threshold (7 pt at ~14 icons) and the apply times (~1.1 s per step for 3 apps on the pre-grace sweep build; ~1.5 s for 4 apps on the final build) are measurements from one Apple Silicon Mac on macOS 27.3, not benchmarks or guarantees.
- **Private API.** `MenuBarClientCore` and the `MBSystemItemIdentifier` values may change in a macOS update. Graceful degradation covers missing classes/selectors and activation errors; it cannot cover a future framework that accepts the call but interprets IDs differently.
- **Refused-AX apps inside `/Applications`** are recorded in `unreadableApps` but never become candidates or owners, so they are not listed with an icon count and are not spacing participants. They can still be added with the picker and hidden — hiding is per bundle, so it does not need the item count — but the app cannot confirm how many icons they own, and if such an app runs outside `/Applications` it triggers a blocker instead.
- **Cache staleness.** A non-running known bundle is never pruned, so the candidate list may keep an app that was closed long ago (if macOS can still resolve its URL). Stale entries are removed once the app is seen running, readable and without menu bar items, and only after a scan that found at least one owner. Temporarily unreadable apps are not pruned.
- **Blockers are not polled.** Re-evaluation happens on the events listed in [7.4](#74-when-hiding-is-reevaluated). A filesystem move without an app relaunch is not observed.
- **Screenshots.** `docs/screenshots/` mixes builds: `spacing.jpg`, `about.jpg` and `hide-permission.jpg` are 1.2.0 captures whose appearance is unchanged in 1.2.1/1.2.2 (Chinese UI with the top-right language switcher), `languages.png` is a five-language 1.2.0 montage, `permission-card-languages.png` is the 1.2.2 four-language permission-card montage (English, 日本語, 한국어, Русский — fully localised), and `hide.jpg` plus the menu bar comparison strips are earlier 1.0.x captures (the old app list predates the Accessibility card and per-app counts).
- **Localization is not exhaustively verified.** The 1.2.0 pass switched through all five languages and checked the window title, sidebar, Spacing/Hide/About, system-item names, preview strip, permission card/feedback, feedback re-rendering and persistence shown in [TESTING.md](TESTING.md#101-language-switching-live). The 1.2.2 pass re-checked the permission card in all five languages (rendered text: en/ko/ru 0 Han / 0 CJK punctuation; ja official Japanese labels) and captured `permission-card-languages.png`. Not every page × language combination was inspected, and translation quality was not reviewed by native speakers. Five languages only; no RTL.
- **macOS UI names can change.** The permission guide's System Settings labels are tied to macOS 27.3's UI and to Apple's names in each language. A future macOS update may rename panes or buttons; re-check the installed localisation resources and Apple's localized support pages when updating the guide for a new macOS release.
- **No automated tests or CI.** Verification is manual; [TESTING.md](TESTING.md) is the evidence record and checklist.
