import AppKit
import ApplicationServices

/// One running application as the inventory scanner sees it.
struct RunningAppDescriptor {
    let pid: pid_t
    let bundleID: String?
    let name: String
    let url: URL?
}

/// One application that currently publishes menu bar items, or whose
/// accessibility tree could not be read.
struct MenuBarOwner: Identifiable, Hashable {
    let pid: pid_t
    let bundleID: String?
    let name: String
    let appURL: URL?
    /// Number of readable items published through AXExtrasMenuBar. Zero for
    /// apps in `unreadableApps`.
    let itemCount: Int
    /// False when the app refused Accessibility or timed out twice.
    let isReadable: Bool
    /// True for apps in a location that macOS 27's menu bar visibility
    /// restriction is known to hide even when they are on the allow list.
    let runsOutsideApplicationsFolder: Bool
    let isSystemOwner: Bool

    var id: String { bundleID ?? "pid-\(pid)" }
}

/// Result of scanning every running app's extras menu bar.
struct MenuBarInventorySnapshot {
    /// Readable owners with at least one menu bar item (includes system owners).
    let owners: [MenuBarOwner]
    /// Apps that refused Accessibility or timed out twice. They may or may not
    /// own items; they are kept for safety checks only.
    let unreadableApps: [MenuBarOwner]
    /// Menu bar items whose owning process has no bundle identifier. Such
    /// items cannot be named in a bundle allow-list.
    let unnameableItemCount: Int
    let unnameableProcessNames: [String]
    let scannedAt: Date
    let scannedAppCount: Int

    /// Menu bar owners that are regular third-party apps with a bundle ID.
    var thirdPartyOwners: [MenuBarOwner] {
        owners.filter { !$0.isSystemOwner && $0.bundleID != nil }
    }

    var systemOwners: [MenuBarOwner] {
        owners.filter { $0.isSystemOwner }
    }

    var thirdPartyVisibleItemCount: Int {
        thirdPartyOwners.reduce(0) { $0 + $1.itemCount }
    }

    /// Distinct third-party apps, even when one app is backed by more than one
    /// process with the same bundle identifier.
    var thirdPartyAppCount: Int {
        Set(thirdPartyOwners.compactMap { $0.bundleID }).count
    }
}

/// Enumerates the real menu bar owners on *this* Mac by reading every running
/// application's `AXExtrasMenuBar` children. No app names, bundle identifiers
/// or counts are hard-coded: one app may publish zero, one or many items, and
/// different Macs have completely different sets of apps.
enum MenuBarInventory {
    private enum BarRead {
        case items(Int)
        case none
        case timedOut
        case refused
    }

    private enum AppRead {
        case items(Int)
        case none
        case unreadable
    }

    // MARK: Descriptors

    /// Builds the scan input on the main thread, dropping XPC services and
    /// extensions that cannot own menu bar items.
    static func descriptors(from apps: [NSRunningApplication], ownPID: pid_t = getpid()) -> [RunningAppDescriptor] {
        var result: [RunningAppDescriptor] = []
        for app in apps {
            let pid = app.processIdentifier
            guard pid > 0, pid != ownPID else { continue }
            if let url = app.bundleURL {
                let path = url.resolvingSymlinksInPath().path
                if path.hasSuffix(".xpc") || path.hasSuffix(".appex") || path.hasSuffix(".service") { continue }
                if path.contains("/XPCServices/") || path.contains("/Contents/PlugIns/") || path.contains("/Contents/Frameworks/") { continue }
            }
            let name = app.localizedName ?? app.bundleURL?.deletingPathExtension().lastPathComponent ?? app.bundleIdentifier ?? "PID \(pid)"
            result.append(RunningAppDescriptor(pid: pid, bundleID: app.bundleIdentifier, name: name, url: app.bundleURL))
        }
        return result
    }

    // MARK: Scan

    /// Reads every app in parallel. No main-thread work happens here; call from
    /// a background queue. Per-app AX timeouts are short (0.15 s, retried once
    /// at 0.5 s), so one hung app cannot stall the scan.
    static func scan(descriptors: [RunningAppDescriptor]) -> MenuBarInventorySnapshot {
        var reads = [AppRead?](repeating: nil, count: descriptors.count)
        let lock = NSLock()

        if !descriptors.isEmpty {
            // Cap concurrency: Accessibility IPC serialises inside the system
            // service, so unbounded parallel reads only add contention.
            let gate = DispatchSemaphore(value: 4)
            DispatchQueue.concurrentPerform(iterations: descriptors.count) { index in
                gate.wait()
                let outcome = readApp(descriptors[index])
                gate.signal()
                lock.lock()
                reads[index] = outcome
                lock.unlock()
            }
        }

        var owners: [MenuBarOwner] = []
        var unreadable: [MenuBarOwner] = []
        var unnameableCount = 0
        var unnameableNames: [String] = []

        for (index, descriptor) in descriptors.enumerated() {
            guard let read = reads[index] else { continue }
            let readable: Bool
            let count: Int
            switch read {
            case .items(let n):
                readable = true
                count = n
            case .none:
                continue
            case .unreadable:
                readable = false
                count = 0
            }

            let isSystem = descriptor.bundleID?.hasPrefix("com.apple.") ?? false
            let outside = isOutsideApplications(descriptor.url)

            if !readable {
                // Only keep apps with a bundle ID; a nameless process cannot be
                // allow-listed anyway and does not help the UI.
                if let bundleID = descriptor.bundleID {
                    unreadable.append(MenuBarOwner(
                        pid: descriptor.pid,
                        bundleID: bundleID,
                        name: descriptor.name,
                        appURL: descriptor.url,
                        itemCount: 0,
                        isReadable: false,
                        runsOutsideApplicationsFolder: outside,
                        isSystemOwner: isSystem
                    ))
                }
                continue
            }

            if count > 0 {
                if let bundleID = descriptor.bundleID {
                    owners.append(MenuBarOwner(
                        pid: descriptor.pid,
                        bundleID: bundleID,
                        name: descriptor.name,
                        appURL: descriptor.url,
                        itemCount: count,
                        isReadable: true,
                        runsOutsideApplicationsFolder: outside,
                        isSystemOwner: isSystem
                    ))
                } else {
                    unnameableCount += count
                    unnameableNames.append(descriptor.name)
                }
            }
        }

        owners.sort { lhs, rhs in
            if lhs.isSystemOwner != rhs.isSystemOwner { return !lhs.isSystemOwner }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
        unreadable.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }

        return MenuBarInventorySnapshot(
            owners: owners,
            unreadableApps: unreadable,
            unnameableItemCount: unnameableCount,
            unnameableProcessNames: unnameableNames,
            scannedAt: Date(),
            scannedAppCount: descriptors.count
        )
    }

    private static func readApp(_ descriptor: RunningAppDescriptor) -> AppRead {
        let appElement = AXUIElementCreateApplication(descriptor.pid)
        switch readBar(appElement, timeout: 0.15) {
        case .items(let count):
            return count > 0 ? .items(count) : .none
        case .none:
            return .none
        case .timedOut, .refused:
            break
        }

        // One retry with a longer timeout for busy apps.
        switch readBar(appElement, timeout: 0.5) {
        case .items(let count):
            return count > 0 ? .items(count) : .none
        case .none:
            return .none
        case .timedOut, .refused:
            return .unreadable
        }
    }

    /// Reads the app's AXExtrasMenuBar and returns how many children it has.
    private static func readBar(_ appElement: AXUIElement, timeout: Float) -> BarRead {
        AXUIElementSetMessagingTimeout(appElement, timeout)

        var barValue: CFTypeRef?
        let barError = AXUIElementCopyAttributeValue(appElement, "AXExtrasMenuBar" as CFString, &barValue)
        if barError == .cannotComplete { return .timedOut }
        guard barError == .success, let barValue = barValue else {
            // Apps such as Little Snitch refuse Accessibility entirely: their
            // attribute list has no AXRole. Accessible apps without a menu bar
            // simply have no AXExtrasMenuBar attribute.
            var names: CFArray?
            let namesError = AXUIElementCopyAttributeNames(appElement, &names)
            if namesError == .cannotComplete { return .timedOut }
            if namesError == .success, let list = names as? [String], !list.contains(kAXRoleAttribute) {
                return .refused
            }
            return .none
        }

        guard CFGetTypeID(barValue) == AXUIElementGetTypeID() else { return .none }
        let bar = barValue as! AXUIElement
        var childrenValue: CFTypeRef?
        let childrenError = AXUIElementCopyAttributeValue(bar, kAXChildrenAttribute as CFString, &childrenValue)
        if childrenError == .cannotComplete { return .timedOut }
        guard childrenError == .success, let children = childrenValue as? [AXUIElement] else {
            return .none
        }
        return .items(children.count)
    }

    // MARK: Location

    /// macOS 27's visibility restriction keeps apps in the system or in
    /// `/Applications`. Apps running from elsewhere (for example a helper the
    /// parent app keeps in `~/Library/Application Support`) are hidden even
    /// when their bundle is on the allow-list. Treat those as "outside".
    // Deliberately not "any Applications folder": the macOS 27 restriction
    // is known to keep /Applications and system locations, so ~/Applications
    // counts as outside until verified otherwise on a real system.
    static func isOutsideApplications(_ url: URL?) -> Bool {
        guard let path = url?.resolvingSymlinksInPath().path, !path.isEmpty else {
            return false
        }
        let allowedPrefixes = ["/Applications/", "/System/", "/usr/", "/Library/Apple/"]
        return !allowedPrefixes.contains { path.hasPrefix($0) }
    }
}
