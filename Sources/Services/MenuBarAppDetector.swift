import AppKit
import Foundation

struct MenuBarApp: Identifiable, Hashable {
    let bundleID: String
    let name: String
    let icon: NSImage
    let isRunning: Bool
    /// Number of menu bar items published by this app, as reported by the
    /// Accessibility inventory. Zero means "unknown" (limited mode).
    let iconCount: Int
    /// True when the app runs from outside the locations macOS keeps visible
    /// during a visibility restriction.
    let isOutsideApplications: Bool

    var id: String { bundleID }

    static func == (lhs: MenuBarApp, rhs: MenuBarApp) -> Bool {
        lhs.bundleID == rhs.bundleID
    }

    func hash(into hasher: inout Hasher) {
        hasher.combine(bundleID)
    }
}

enum MenuBarAppDetector {
    /// Fallback used only while Accessibility is not granted. It cannot see
    /// the real status items, so it lists running background apps that live in
    /// an Applications folder and declare themselves UI agents. This is a
    /// best-effort hint list; with Accessibility granted the inventory is the
    /// single source of truth and this list is never consulted.
    static func fallbackBundleIDs(running: [NSRunningApplication], ownBundleID: String) -> Set<String> {
        var ids = Set<String>()
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let userApplications = home + "/Applications/"
        for app in running {
            guard let bundleID = app.bundleIdentifier,
                  bundleID != ownBundleID,
                  !bundleID.hasPrefix("com.apple."),
                  let url = app.bundleURL else { continue }
            let path = url.resolvingSymlinksInPath().path
            guard path.hasSuffix(".app"),
                  path.hasPrefix("/Applications/") || path.hasPrefix(userApplications) else { continue }
            guard !path.contains("/Contents/Frameworks/"),
                  !path.contains("/Contents/PlugIns/"),
                  !path.contains("/Contents/XPCServices/") else { continue }
            let plist = NSDictionary(contentsOf: url.appendingPathComponent("Contents/Info.plist")) as? [String: Any] ?? [:]
            let uiElement = (plist["LSUIElement"] as? Bool) ?? ((plist["LSUIElement"] as? String) == "1")
            let backgroundOnly = (plist["LSBackgroundOnly"] as? Bool) ?? ((plist["LSBackgroundOnly"] as? String) == "1")
            if backgroundOnly { continue }
            if uiElement || app.activationPolicy == .accessory {
                ids.insert(bundleID)
            }
        }
        return ids
    }

    /// Builds the visible candidate list for the spacing chips and the hide page.
    ///
    /// With Accessibility, the list comes from the live inventory (every app
    /// that actually publishes menu bar items, including apps outside
    /// `/Applications` and apps with several items). Pinned/hidden apps are
    /// merged in so settings survive apps being closed. Without Accessibility
    /// it falls back to the generic hint list.
    static func candidateApps(
        running: [NSRunningApplication],
        pinned: Set<String>,
        hidden: Set<String>,
        ownBundleID: String,
        inventory: MenuBarInventorySnapshot?,
        accessibilityTrusted: Bool,
        knownCounts: [String: Int],
        knownBundles: Set<String>
    ) -> [MenuBarApp] {
        let useInventory = accessibilityTrusted && inventory != nil
        var bundleIDs = Set<String>()
        var discoveredCounts: [String: Int] = [:]
        var inventoryURLs: [String: URL] = [:]
        var inventoryNames: [String: String] = [:]

        if useInventory, let inventory = inventory {
            for owner in inventory.thirdPartyOwners {
                guard let bundleID = owner.bundleID, bundleID != ownBundleID else { continue }
                bundleIDs.insert(bundleID)
                discoveredCounts[bundleID, default: 0] += owner.itemCount
                if let url = owner.appURL { inventoryURLs[bundleID] = url }
                if inventoryNames[bundleID] == nil { inventoryNames[bundleID] = owner.name }
            }
            bundleIDs.formUnion(pinned)
            bundleIDs.formUnion(hidden)
        } else {
            bundleIDs = fallbackBundleIDs(running: running, ownBundleID: ownBundleID)
            bundleIDs.formUnion(pinned)
            bundleIDs.formUnion(hidden)
        }
        bundleIDs.formUnion(knownBundles)

        let runningByBundle = Dictionary(
            running.filter { $0.bundleIdentifier != nil }.map { ($0.bundleIdentifier!, $0) },
            uniquingKeysWith: { first, _ in first }
        )

        var apps: [MenuBarApp] = []
        for bundleID in bundleIDs {
            let runningApp = runningByBundle[bundleID]
            let url = runningApp?.bundleURL
                ?? inventoryURLs[bundleID]
                ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID)
            if runningApp == nil && url == nil { continue }
            let name = runningApp?.localizedName
                ?? inventoryNames[bundleID]
                ?? url?.deletingPathExtension().lastPathComponent
                ?? bundleID
            let icon: NSImage
            if let runningApp = runningApp {
                icon = runningApp.icon ?? NSWorkspace.shared.icon(forFile: url?.path ?? "")
            } else if let url = url {
                icon = NSWorkspace.shared.icon(forFile: url.path)
            } else {
                icon = NSWorkspace.shared.icon(for: .application)
            }
            let count = discoveredCounts[bundleID] ?? knownCounts[bundleID] ?? 0
            apps.append(MenuBarApp(
                bundleID: bundleID,
                name: name,
                icon: icon,
                isRunning: runningApp != nil && !(runningApp?.isTerminated ?? false),
                iconCount: count,
                isOutsideApplications: MenuBarInventory.isOutsideApplications(url)
            ))
        }

        return apps.sorted { lhs, rhs in
            if lhs.isRunning != rhs.isRunning { return lhs.isRunning && !rhs.isRunning }
            return lhs.name.localizedStandardCompare(rhs.name) == .orderedAscending
        }
    }

    /// Every other running app that can be added manually from the picker.
    /// Unlike `candidateApps` this deliberately includes regular apps too,
    /// because any app may create a status item even without LSUIElement.
    static func otherRunningApps(running: [NSRunningApplication], excluding: Set<String>, ownBundleID: String) -> [MenuBarApp] {
        var apps: [MenuBarApp] = []
        var seen = Set<String>()
        for app in running {
            guard let bundleID = app.bundleIdentifier,
                  bundleID != ownBundleID,
                  bundleID != "com.apple.finder",
                  !bundleID.hasPrefix("com.apple."),
                  !excluding.contains(bundleID),
                  !seen.contains(bundleID),
                  let url = app.bundleURL else { continue }
            let path = url.resolvingSymlinksInPath().path
            if path.hasSuffix(".xpc") || path.hasSuffix(".appex") || path.hasSuffix(".service") { continue }
            if path.contains("/Contents/Frameworks/") || path.contains("/Contents/PlugIns/") || path.contains("/XPCServices/") { continue }
            seen.insert(bundleID)
            apps.append(MenuBarApp(
                bundleID: bundleID,
                name: app.localizedName ?? url.deletingPathExtension().lastPathComponent,
                icon: app.icon ?? NSWorkspace.shared.icon(forFile: url.path),
                isRunning: !app.isTerminated,
                iconCount: 0,
                isOutsideApplications: MenuBarInventory.isOutsideApplications(url)
            ))
        }
        return apps.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}
