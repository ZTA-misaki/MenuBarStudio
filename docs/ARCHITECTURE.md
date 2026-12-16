# Architecture

This document describes how MenuBar Studio 1.1.1 is put together: the inventory that discovers menu bar owners on an arbitrary Mac, how candidate lists are derived, how spacing is applied and how hiding is activated (and paused) safely. It also records the negative-spacing research that shaped the slider range.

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

The main pieces:

| Piece | File | Role |
| --- | --- | --- |
| `AppModel` | `Sources/Models/AppModel.swift` | Single source of truth: spacing, hidden sets, inventory, candidates, blockers, persistence |
| `MenuBarInventory` | `Sources/Services/MenuBarInventory.swift` | Parallel `AXExtrasMenuBar` scan, owner/unreadable/unnameable classification, location check |
| `MenuBarAppDetector` | `Sources/Services/MenuBarAppDetector.swift` | Candidate list from the inventory (or fallback heuristic), picker list |
| `SpacingService` | `Sources/Services/SpacingService.swift` | Writes host preferences; relaunches participants and waits for them |
| `HostPreferences` | `Sources/Services/HostPreferences.swift` | `CFPreferences` access to the per-host global spacing keys |
| `VisibilityService` | `Sources/Services/VisibilityService.swift` | Assertion lifecycle and state reporting |
| `VisibilityShim` | `Sources/Services/VisibilityShim.h/.m` | Objective-C runtime bridge to the private framework |
| `AccessibilityPermission` | `Sources/Services/AccessibilityPermission.swift` | `AXIsProcessTrusted`, grant request, permission-pane URL |
| `Shell` | `Sources/Services/Shell.swift` | Minimal timed `Process` helper (only `/usr/bin/open`) |
| SwiftUI views | `Sources/Views/*.swift` | Spacing page, hide page, permission card, about page, shared components |
| `AppDelegate` | `Sources/AppDelegate.swift` | Window, status item, app menu, app lifecycle |

## 3. Process lifecycle and threading

`main.swift` enters `NSApplication` and creates `AppDelegate` on the main actor. `applicationDidFinishLaunching` sets the dark appearance, builds the menu, calls `AppModel.start()`, creates the main window (`NSHostingView<RootView>`) and the menu bar `NSStatusItem`, and shows the window. Closing the last window does not quit (`applicationShouldTerminateAfterLastWindowClosed` returns `false`); the app stays in the menu bar and Dock (`.regular` activation policy). `applicationWillTerminate` calls `AppModel.shutdown()`, which cancels pending tasks, removes the workspace and activation observers, invalidates the permission timer, persists settings and releases the hiding assertion.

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

- `hiddenCount` = `hiddenSystemIDs.count + hiddenSystemBundles.count + hiddenAppBundles.count`; `isHidingActive` = `hiddenCount > 0`. The count reflects selected entries, not icons.
- `isVisibilityBlocked` — true when `visibilityPhase` is `.failed` (blockers, unavailable API or an activation error).
- `inventorySummaryText` — `已识别 <thirdPartyAppCount> 个应用 · <thirdPartyVisibleItemCount> 个菜单栏图标`, only when trusted and a snapshot exists.
- `pendingSpacingChange` — rounded slider values differ from the last applied values.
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

`AppModel.applySpacing(force:)`:

- target = rounded `spacing` / `padding`. If not forced and the targets already equal `appliedSpacing/appliedPadding` **and** the host preferences already equal the targets, it does nothing (`当前间距已生效`).
- An `applyInFlight` flag prevents overlapping applies. While in flight, `spacingPhase == .applying`; the target bundle list is snapshotted before the async call.
- It awaits `SpacingService.apply(spacing:padding:restartBundles:)`, then sets `appliedSpacing/appliedPadding` to the target **even if some restarts failed** (the preference was written).
- On success with no failures: `已应用到 N 个应用 · 用时 X 秒`; if nothing was restarted, either `已保存设置 · 当前没有需要重启的菜单栏应用` or, when every target was skipped, `已保存设置，应用下次启动时生效`.
- On failures: phase `.failed("已写入设置，但 N 个应用未能自动重启")`, note `可手动重新打开这些应用，或在下次调节时重试`.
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

Exact user-facing messages (shown in the error row under the status banner and stored in the failed phase):

- Own app: `「菜单栏工坊」当前不在 Applications 文件夹中。隐藏生效时 macOS 会把应用自己的菜单栏图标也一起隐藏，请先把它移到「应用程序」文件夹并重新打开。`
- Unnameable: `发现 N 个无法识别所属应用的菜单栏图标（A、B、C）。它们无法被允许保留，为避免误隐藏，已暂停隐藏；退出这些进程后会自动重试。`
- Outside apps: `这些应用不在 Applications 文件夹中：A、B。macOS 在隐藏生效时会强制隐藏它们。请把它们移到「应用程序」后重新打开，或先将它们设为隐藏。`
- Unreadable outside apps: `无法读取这些应用的菜单栏内容，且它们不在 Applications 文件夹中：A、B。为避免误隐藏，已暂停隐藏；请退出它们或授予其辅助功能访问后重试。`

When blockers exist, `applyVisibilityNow` calls `visibility.invalidate()` and sets the phase to `.failed(blockers.joined(separator: "\n"))`. All icons stay visible; any assertion from an earlier configuration is released. If a visible outside app is itself marked hidden (or the user quits it, moves it into `/Applications` and reopens it, or grants Accessibility so an unreadable app can be read), the blocker list changes and hiding is retried. Apps outside `/Applications` that the user deliberately marks hidden are *not* blockers — they are removed from the allow-list on purpose.

UI consequences of a blocked state: the hide page pill reads `N 项待生效`; the header banner reads `隐藏暂未生效 · N 项待处理` with `当前所有图标仍然可见。请先处理下方提示；处理完成后会自动重试隐藏。`; the sidebar shows `隐藏未生效`; the About status shows `暂未生效`.

### 7.4 When hiding is (re)evaluated

- Toggling a system item, system extra, app, or adding an app from the picker → `persistAll()` and `scheduleVisibilityApply()` (140 ms). `applyVisibilityNow` recomputes the allow-list and blockers from current state.
- `全部显示` (`revealAll`) cancels pending applies, clears all three hidden sets, persists them and calls `applyVisibilityNow()` immediately → `invalidate()`.
- Launch with saved hidden entries → apply 650 ms after start.
- App launch/terminate → apply 260 ms later untrusted, or 320 ms later plus an inventory scan in 450 ms when trusted. Because the apply at 320 ms may run before the scan at 450 ms finishes, a scan can discover a new blocker afterwards; when the blocker list changes, `refreshInventory` schedules another apply in 80 ms, which then pauses hiding.
- Permission revoked while hiding → inventory is dropped, candidates switch to fallback, and an apply is scheduled so the own-app placement check is still respected.
- Permission granted while hiding → inventory scan; changed blockers trigger re-apply.
- Blockers are **not** polled on a timer. Moving an app into `/Applications` without any other state change is not detected until something triggers a refresh (typically quitting/reopening the app, which fires workspace notifications, or switching hide selections). The reliable workflow is: quit the app, move it, reopen it.

### 7.5 Hiding side effects and limits

While the assertion is active, macOS treats the menu bar as restricted: clicking the clock's Notification Center and the microphone/camera indicators may be affected, and hiding the clock item removes the date and time. These are system behaviours of the same mechanism; quitting MenuBar Studio or pressing `全部显示` restores them. The app does not attempt to hide the menu bar itself or individual icons inside an app.

## 8. Accessibility permission

### 8.1 What macOS 27.3 changed

On macOS 27.3, `AXIsProcessTrustedWithOptions(prompt: true)` no longer shows the old "Open System Settings / Deny" alert and no longer adds the app to the Accessibility list by itself. The system logs show `display=forceShow` → `phase=notEntitled` → `phase=recentlyDenied via=bundle`, but nothing visible happens. The permission list is **System Settings → Privacy & Security → System & App Protection Override** (Simplified Chinese: **系统与 App 保护覆盖**); the `Privacy_Accessibility` preference anchor opens it. There is no per-app switch: the user must click **+**, choose 菜单栏工坊 (from Recently Requested, or via Choose App… → Applications), and in the dialog choose **覆盖系统保护 / Override System Protections** — not **选择 Apps / Choose Apps**, which grants only limited access — then confirm the five warnings, allow the override, enter the Mac password and choose 修改设置. The app sees the new trust state within about 1–2 s, with no restart.

The 1.1.0 card assumed the earlier prompt/switch flow. In 1.1.1 the card prints the four steps, the primary button opens the pane directly, and both buttons give visible feedback.

### 8.2 `AccessibilityPermission`

`Sources/Services/AccessibilityPermission.swift`:

- `isTrusted` → `AXIsProcessTrusted()`
- `settingsURL` → `x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility`
- `openSettings()` → opens `settingsURL`
- `beginGrantFlow()` → calls `AXIsProcessTrustedWithOptions([kAXTrustedCheckOptionPrompt: true])` to register the request (so the app can appear under "Recently Requested"), then calls `openSettings()`. On macOS 27.3 the prompt call is suppressed; opening the pane is what actually lets the user grant access. On earlier systems the prompt may also appear.

The app never modifies TCC itself and never asks for an administrator password; the override is performed by the user in System Settings.

### 8.3 `AppModel` state and flow

Relevant published state:

- `accessibilityTrusted: Bool` — last observed `AXIsProcessTrusted()`.
- `accessibilityFeedback: String` — the visible line under the card's buttons (initially empty). Not persisted.
- `lastAccessibilityCheck: Date?` — set by the two card actions and by the activation handler. Not persisted.

`AccessibilityCard` shows `accessibilityFeedback` whenever it is non-empty and shows a `正在扫描菜单栏…` spinner while `inventoryScanning` is true. Feedback timestamps use `HH:mm:ss` with the `zh_CN` locale.

Button actions:

- **打开授权设置…** → `beginAccessibilityGrantFlow()`: calls `AccessibilityPermission.beginGrantFlow()`, sets `lastAccessibilityCheck`, and sets the feedback to `已打开「系统与 App 保护覆盖」页面。请按上方步骤点「+」添加「菜单栏工坊」，并选择「覆盖系统保护 / Override System Protections」。完成后回到本窗口，约 1–2 秒自动识别。`
- **重新检查** → `recheckAccessibility()`: never returns silently. It always sets `lastAccessibilityCheck` and a feedback string:
  - trusted and previously untrusted → `accessibilityTrusted = true`, feedback `已检测到授权，正在读取这台 Mac 的菜单栏清单…`, `refreshInventory()`, and a visibility re-apply if hiding is active;
  - trusted and already trusted → `已授权（HH:mm:ss 检查）。` and `refreshInventory()`;
  - not trusted → resets inventory/candidates if trust was lost, and sets `尚未检测到授权（HH:mm:ss 检查）。请在「隐私与安全性 → 系统与 App 保护覆盖」中点「+」添加「菜单栏工坊」，并在弹窗中选择「覆盖系统保护」；若误点了「选择 Apps」，请用「−」移除后重新添加。完成后会自动识别，也可再点「重新检查」。`

Automatic detection:

- A 1.5 s repeating `Timer` calls `checkAccessibilityStatus()`. It returns early when `isTrusted` equals `accessibilityTrusted`; when trust flips it updates `accessibilityTrusted` and feedback:
  - granted → feedback `已检测到授权，正在读取这台 Mac 的菜单栏清单…`, `refreshInventory()`, visibility re-apply if hiding is active;
  - revoked → feedback `授权已失效；已回到推测模式。需要重新授权时请点「打开授权设置…」。`, then resets the inventory state and fallback candidates.
- `start()` also installs an observer for `NSApplication.didBecomeActiveNotification` → `handleAppBecameActive()`. When the user returns from System Settings this calls `checkAccessibilityStatus()`; if trust is still false and a check has happened before (`lastAccessibilityCheck != nil`), it refreshes `lastAccessibilityCheck` and the timestamped "尚未检测到授权…" feedback. If the app is trusted but the inventory is missing and not currently scanning, it refreshes the inventory. This is what makes returning to the window visibly update the line.
- `shutdown()` removes the activation observer along with the workspace observers.

`resetInventoryForUntrusted()` is shared by the timer, the re-check button and the activation handler: bump `inventoryGeneration`, cancel a pending inventory task, set `inventory = nil`, `inventoryScanning = false`, rebuild fallback candidates, and schedule a visibility apply if hiding is active (only the own-location blocker can run then).

`Info.plist` contains `NSAccessibilityUsageDescription` explaining the read-only use of `AXExtrasMenuBar`; the first-run card explains the same. The permission is not required to launch, and revoking it does not crash the app. The About page shows `辅助功能 已授权 / 未授权 / 扫描中…` and its 权限与隐私 row mentions the manual add + override flow.

Because builds are ad-hoc signed, the grant is tied to the signed binary: rebuilding from source or replacing the app with a new release can make macOS treat it as a new app and the grant may no longer apply. Remove a stale entry with **−** and add the new build again with **+** and **覆盖系统保护**.

### 8.4 Untested path

The 1.1.1 permission UI flow (pane opening, timestamped feedback, activation refresh, prompt-suppression logs) was verified live on macOS 27.3. The actual grant (**+**, **覆盖系统保护**, five warnings, password) and the live `AXExtrasMenuBar` inventory were **not** exercised: granting requires the user's password and confirmation dialogs, and the permission remained ungranted during testing. See [TESTING.md](TESTING.md#6-accessibility-inventory-path-what-is-and-is-not-verified).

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

AppKit also stores the main window frame via `setFrameAutosaveName("MenuBarStudio.MainWindow.v3")`. No menu bar item titles, inventory snapshots or accessibility tree content are persisted; the unnameable process names exist only in the in-memory snapshot.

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
├── AppDelegate.swift             main menu, NSWindow + NSHostingView, NSStatusItem, left/right click handling
├── Models/
│   ├── AppModel.swift            state, actions, inventory refresh, blockers, persistence
│   └── SystemItem.swift          SystemItem.all (9 IDs) and SystemExtra.all (4 bundles)
├── Services/
│   ├── AccessibilityPermission.swift   AX trust, grant request, permission-pane URL
│   ├── HostPreferences.swift           CFPreferences get/set/remove for the host keys
│   ├── MenuBarInventory.swift          descriptors, scan, AX reads, outside-Applications check
│   ├── MenuBarAppDetector.swift        fallback heuristic, candidateApps, otherRunningApps
│   ├── SpacingService.swift            spacing ranges, write, parallel relaunch with grace/settle
│   ├── VisibilityService.swift         assertion lifecycle + state callback
│   ├── VisibilityShim.h / .m           private framework dlopen/objc_msgSend bridge
│   └── Shell.swift                     timed Process helper used for /usr/bin/open
└── Views/
    ├── RootView.swift             sidebar, tab switching, status card
    ├── SpacingPage.swift          preview, sliders, apply card, participant chips
    ├── HidePage.swift             system/extras/apps grids, picker sheet, banners, error rows
    ├── AccessibilityCard.swift    first-run Accessibility permission card
    ├── AboutPage.swift            version, features, how-it-works, live status
    ├── Components.swift           shared cards, sliders, toggles, badges
    └── Theme.swift                colors, gradients, fonts
```

The status item uses the SF Symbol `slider.horizontal.3`. Left-click toggles the window; right-click opens a menu with "Open", "Restore hidden icons (N)" (only while hiding is active) and "Quit". The app uses the `.regular` activation policy, so it also appears in the Dock and app switcher while running; closing the window leaves it running in the menu bar.

### Build notes

- `Scripts/build.sh` compiles the Objective-C shim with `clang -fobjc-arc -O2`, then all `Sources/**/*.swift` in sorted order with `swiftc -swift-version 5 -O -target arm64-apple-macos27.0 -import-objc-header Sources/Services/VisibilityShim.h`, links the object file, copies `Resources/Info.plist` and icon assets, and runs `codesign --force --deep --sign - --timestamp=none`.
- The project is in Swift 5 language mode; `AppModel` is marked `@MainActor` and uses `ObservableObject` / `@Published` (Combine). SwiftUI's `@State` is a macro in this SDK and its plugin is not shipped with the Command Line Tools, so views store the underlying `State` wrapper explicitly (`private var _x = State<...>(wrappedValue: ...)`) instead of using the `@State` attribute. New code should follow that pattern.
- The app is not sandboxed (the hiding mechanism and cross-app AX access would not work in a sandbox) and requests no TCC permissions other than Accessibility. It has no entitlements file.

## 11. Known constraints and untested paths

- **Live Accessibility inventory is not end-to-end verified.** The build machine never granted Accessibility (on macOS 27.3, granting requires the user's Mac password and five confirmation dialogs; the permission remained ungranted), so `MenuBarInventory.scan` against real apps, the 0.15/0.5 s timeout behaviour and the real unnameable/outside/unreadable detections were not exercised live. The 1.1.1 permission UI flow (pane opening, timestamped feedback, activation refresh, prompt-suppression logs) was verified live. The aggregation and safety logic was exercised with a simulated snapshot (test-only build, not shipped); see [TESTING.md](TESTING.md#6-accessibility-inventory-path-what-is-and-is-not-verified) for the checklist to run once permission is granted. Everything else (fallback discovery, spacing apply/restart, hiding, restore, persistence) was tested live on macOS 27.3.
- **One machine.** Results such as the overflow threshold (7 pt at ~14 icons) and the apply times (~1.1 s per step for 3 apps on the pre-grace sweep build; ~1.5 s for 4 apps on the final build) are measurements from one Apple Silicon Mac on macOS 27.3, not benchmarks or guarantees.
- **Private API.** `MenuBarClientCore` and the `MBSystemItemIdentifier` values may change in a macOS update. Graceful degradation covers missing classes/selectors and activation errors; it cannot cover a future framework that accepts the call but interprets IDs differently.
- **Refused-AX apps inside `/Applications`** are recorded in `unreadableApps` but never become candidates or owners, so they are not listed with an icon count and are not spacing participants. They can still be added with the picker and hidden — hiding is per bundle, so it does not need the item count — but the app cannot confirm how many icons they own, and if such an app runs outside `/Applications` it triggers a blocker instead.
- **Cache staleness.** A non-running known bundle is never pruned, so the candidate list may keep an app that was closed long ago (if macOS can still resolve its URL). Stale entries are removed once the app is seen running, readable and without menu bar items, and only after a scan that found at least one owner. Temporarily unreadable apps are not pruned.
- **Blockers are not polled.** Re-evaluation happens on the events listed in [7.4](#74-when-hiding-is-reevaluated). A filesystem move without an app relaunch is not observed.
- **Screenshots.** `docs/screenshots/` mixes builds: `spacing.jpg`, `about.jpg` and `hide-permission.jpg` are 1.1.1 captures; `hide.jpg` and the menu bar comparison strips are earlier 1.0.x captures (the old app list predates the Accessibility card and per-app counts).
- **Localization.** UI strings are Simplified Chinese only; no localization layer exists.
- **No automated tests or CI.** Verification is manual; [TESTING.md](TESTING.md) is the evidence record and checklist.
