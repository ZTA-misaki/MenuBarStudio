import AppKit
import Foundation

struct SpacingRestartResult {
    let restarted: [String]
    let failed: [String]
    let skipped: [String]
    let duration: TimeInterval
}

/// Applies the icon spacing preferences and makes running third-party menu bar
/// apps pick them up again.
///
/// On macOS 27 AppKit reads `NSStatusItemSpacing` when a status item is
/// created. System items keep their own fixed spacing; third-party apps adopt
/// the new value after they are relaunched. We relaunch the participating apps
/// in parallel so the real menu bar reflects the slider as quickly as macOS
/// allows.
///
/// Apple's own menu bar agents (weather, input menu) are deliberately not
/// relaunched: launchd throttles them to roughly one restart per 10 seconds
/// when they are terminated repeatedly, which made applies slow and produced
/// spurious failures. Their spacing stays under the system's control.
enum SpacingService {
    /// The usable range on macOS 27. Negative values are accepted by the
    /// preference but ignored for variable-length status items (what real menu
    /// bar apps use), so the slider starts at 0. Very large values can make
    /// macOS fold items behind an overflow indicator, which the UI explains.
    static let spacingRange: ClosedRange<Int> = 0...16

    struct CurrentValues {
        let spacing: Int
        let spacingWasSet: Bool
    }

    static func readCurrent() -> CurrentValues {
        let s = HostPreferences.integer(forKey: HostPreferences.spacingKey)
        return CurrentValues(
            spacing: clamp(s ?? HostPreferences.systemDefaultSpacing, to: spacingRange),
            spacingWasSet: s != nil
        )
    }

    static func clamp(_ value: Int, to range: ClosedRange<Int>) -> Int {
        min(max(value, range.lowerBound), range.upperBound)
    }

    static func write(spacing: Int) {
        HostPreferences.setInteger(clamp(spacing, to: spacingRange), forKey: HostPreferences.spacingKey)
    }

    /// Writes the preference and relaunches the given running apps.
    /// All work is off the main thread; the caller awaits the result.
    static func apply(spacing: Int, restartBundles: [String]) async -> SpacingRestartResult {
        let start = Date()
        write(spacing: spacing)

        let running = NSWorkspace.shared.runningApplications
        var targets: [(bundleID: String, pid: pid_t, url: URL)] = []
        var skipped: [String] = []
        var treated = Set<String>()

        for bundleID in restartBundles where !treated.contains(bundleID) {
            treated.insert(bundleID)
            guard let app = running.first(where: { $0.bundleIdentifier == bundleID && !$0.isTerminated }),
                  let url = app.bundleURL else {
                skipped.append(bundleID)
                continue
            }
            targets.append((bundleID, app.processIdentifier, url))
        }

        if targets.isEmpty {
            return SpacingRestartResult(restarted: [], failed: [], skipped: skipped, duration: Date().timeIntervalSince(start))
        }

        let outcomes = await withTaskGroup(of: (String, Bool).self, returning: [(String, Bool)].self) { group in
            for target in targets {
                group.addTask {
                    let ok = await restartApp(bundleID: target.bundleID, oldPID: target.pid, appURL: target.url)
                    return (target.bundleID, ok)
                }
            }
            var results: [(String, Bool)] = []
            for await outcome in group {
                results.append(outcome)
            }
            return results
        }

        let restarted = outcomes.filter { $0.1 }.map { $0.0 }
        let failed = outcomes.filter { !$0.1 }.map { $0.0 }
        return SpacingRestartResult(
            restarted: restarted,
            failed: failed,
            skipped: skipped,
            duration: Date().timeIntervalSince(start)
        )
    }

    private static func restartApp(bundleID: String, oldPID: pid_t, appURL: URL) async -> Bool {
        // 1. Terminate the old instance gracefully so the app can save state.
        // Verify the PID still belongs to the expected bundle before touching
        // it: PIDs are recycled, and signalling a recycled PID would hit an
        // unrelated process.
        guard let oldApp = NSRunningApplication(processIdentifier: oldPID),
              oldApp.bundleIdentifier == bundleID, !oldApp.isTerminated else {
            return false
        }
        oldApp.terminate()
        var exited = await waitUntil(timeout: 2.0) { !isAlive(pid: oldPID) }
        if !exited, oldApp.bundleIdentifier == bundleID, !oldApp.isTerminated {
            oldApp.forceTerminate()
            exited = await waitUntil(timeout: 1.2) { !isAlive(pid: oldPID) }
        }
        if !exited { return false }

        // Let the menu bar release the old status items.
        try? await Task.sleep(nanoseconds: 180_000_000)

        // Some third-party menu bar helpers (for example login-item agents
        // kept in Application Support) are respawned by launchd or their
        // parent app. Give those a grace period so we do not start a second
        // copy next to the one the system just relaunched.
        if MenuBarInventory.isOutsideApplications(appURL) {
            let respawned = await waitForNewInstance(bundleID: bundleID, oldPID: oldPID, timeout: 1.4)
            if respawned {
                try? await Task.sleep(nanoseconds: 700_000_000)
                return true
            }
        } else {
            // Most apps in /Applications are user-launched and stay gone after
            // SIGTERM, but a few install a launchd agent with KeepAlive. A short
            // grace window avoids starting a duplicate next to theirs.
            let respawned = await waitForNewInstance(bundleID: bundleID, oldPID: oldPID, timeout: 0.3)
            if respawned {
                try? await Task.sleep(nanoseconds: 700_000_000)
                return true
            }
        }

        // 2. Launch the app again in the background, without activating it.
        let configuration = NSWorkspace.OpenConfiguration()
        configuration.activates = false
        _ = try? await NSWorkspace.shared.openApplication(
            at: appURL.resolvingSymlinksInPath(),
            configuration: configuration
        )

        let relaunched = await waitForNewInstance(bundleID: bundleID, oldPID: oldPID, timeout: 10.0)
        if relaunched {
            // Give the app time to recreate all of its status items before we
            // tell the UI that the new spacing is in effect.
            try? await Task.sleep(nanoseconds: 700_000_000)
        }
        return relaunched
    }

    private static func isAlive(pid: pid_t) -> Bool {
        guard let app = NSRunningApplication(processIdentifier: pid) else {
            return false
        }
        return !app.isTerminated
    }

    private static func waitForNewInstance(bundleID: String, oldPID: pid_t, timeout: TimeInterval) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            let apps = NSWorkspace.shared.runningApplications
            if apps.contains(where: { $0.bundleIdentifier == bundleID && $0.processIdentifier != oldPID && !$0.isTerminated }) {
                return true
            }
            try? await Task.sleep(nanoseconds: 90_000_000)
        }
        return false
    }

    private static func waitUntil(timeout: TimeInterval, _ condition: () -> Bool) async -> Bool {
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            if condition() { return true }
            try? await Task.sleep(nanoseconds: 45_000_000)
        }
        return condition()
    }
}
