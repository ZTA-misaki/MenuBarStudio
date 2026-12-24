import AppKit
import Combine
import SwiftUI

// Split out of AppModel.swift for readability; same type, same module.
extension AppModel {
    // MARK: Visibility actions

    func setSystemItem(_ id: Int, hidden: Bool) {
        if hidden {
            hiddenSystemIDs.insert(id)
        } else {
            hiddenSystemIDs.remove(id)
        }
        persistAll()
        scheduleVisibilityApply()
    }

    func setSystemExtra(_ bundleID: String, hidden: Bool) {
        if hidden {
            hiddenSystemBundles.insert(bundleID)
        } else {
            hiddenSystemBundles.remove(bundleID)
        }
        persistAll()
        scheduleVisibilityApply()
    }

    func setApp(_ bundleID: String, hidden: Bool) {
        if hidden {
            hiddenAppBundles.insert(bundleID)
        } else {
            hiddenAppBundles.remove(bundleID)
        }
        persistAll()
        scheduleVisibilityApply()
    }

    func revealAll() {
        if legacyDividerActive {
            legacyDividerActive = false
            defaults.set(false, forKey: "legacyDividerHidden")
            legacyDivider.setActive(false)
        }
        hiddenSystemIDs.removeAll()
        hiddenSystemBundles.removeAll()
        hiddenAppBundles.removeAll()
        persistAll()
        pendingVisibilityTask?.cancel()
        pendingVisibilityTask = nil
        applyVisibilityNow()
    }

    /// Experimental macOS 14–26 hide: expands/collapses the ↕ separator status
    /// item. Turning it off keeps the small separator in the menu bar so it can
    /// be Command-dragged; quitting removes the separator entirely.
    func setLegacyDividerActive(_ active: Bool) {
        guard isLegacyHidingAvailable else { return }
        legacyDividerActive = active
        defaults.set(active, forKey: "legacyDividerHidden")
        legacyDivider.setActive(active)
    }

    /// Adds an arbitrary running app from the picker and hides it right away.
    func addAppToHide(_ bundleID: String) {
        pinnedAppBundles.insert(bundleID)
        hiddenAppBundles.insert(bundleID)
        persistAll()
        refreshCandidates()
        scheduleVisibilityApply()
    }

    func isSystemHidden(_ id: Int) -> Bool { hiddenSystemIDs.contains(id) }
    func isSystemExtraHidden(_ bundleID: String) -> Bool { hiddenSystemBundles.contains(bundleID) }
    func isAppHidden(_ bundleID: String) -> Bool { hiddenAppBundles.contains(bundleID) }

    /// Reasons hiding cannot be activated safely right now.
    ///
    /// The visibility assertion can only allow or deny whole bundles, and on
    /// macOS 27 it additionally drops apps that run from outside Applications.
    /// Items owned by a process without a bundle ID cannot be allow-listed at
    /// all. Instead of silently hiding icons the user wanted to keep, we refuse
    /// to activate and explain what to do. When Accessibility is not granted
    /// only the app's own location can be checked; the UI makes that limitation
    /// explicit and the full checks run as soon as permission is granted.
    func visibilityBlockers() -> [String] {
        var blockers: [String] = []
        let bundleHidden = hiddenSystemBundles.union(hiddenAppBundles)

        if MenuBarInventory.isOutsideApplications(Bundle.main.bundleURL) {
            blockers.append(tf(
                "「%1$@」当前不在 Applications 文件夹中。隐藏生效时 macOS 会把应用自己的菜单栏图标也一起隐藏，请先把它移到「应用程序」文件夹并重新打开。",
                t("菜单栏工坊")
            ))
        }

        guard accessibilityTrusted, let inventory = inventory else {
            return blockers
        }

        if inventory.unnameableItemCount > 0 {
            let names = Array(inventory.unnameableProcessNames.prefix(3)).joined(separator: language.listSeparator)
            blockers.append(tf(
                "发现 %1$d 个无法识别所属应用的菜单栏图标（%2$@）。它们无法被允许保留，为避免误隐藏，已暂停隐藏；退出这些进程后会自动重试。",
                inventory.unnameableItemCount, names
            ))
        }

        let visibleOutside = inventory.owners.filter { owner in
            guard !owner.isSystemOwner,
                  let bundleID = owner.bundleID,
                  !bundleHidden.contains(bundleID) else { return false }
            return owner.runsOutsideApplicationsFolder
        }
        if !visibleOutside.isEmpty {
            let names = visibleOutside.map { $0.name }.joined(separator: language.listSeparator)
            blockers.append(tf(
                "这些应用不在 Applications 文件夹中：%1$@。macOS 在隐藏生效时会强制隐藏它们。请把它们移到「应用程序」后重新打开，或先将它们设为隐藏。",
                names
            ))
        }

        let unreadableOutside = inventory.unreadableApps.filter { owner in
            guard !owner.isSystemOwner,
                  let bundleID = owner.bundleID,
                  !bundleHidden.contains(bundleID) else { return false }
            return owner.runsOutsideApplicationsFolder
        }
        if !unreadableOutside.isEmpty {
            let names = unreadableOutside.map { $0.name }.joined(separator: language.listSeparator)
            blockers.append(tf(
                "无法读取这些应用的菜单栏内容，且它们不在 Applications 文件夹中：%1$@。为避免误隐藏，已暂停隐藏；请退出它们或授予其辅助功能访问后重试。",
                names
            ))
        }

        return blockers
    }

    func scheduleVisibilityApply(delay: UInt64 = 140_000_000) {
        pendingVisibilityTask?.cancel()
        pendingVisibilityTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: delay)
            guard !Task.isCancelled else { return }
            self?.applyVisibilityNow()
        }
    }

    func applyVisibilityNow() {
        pendingVisibilityTask?.cancel()
        pendingVisibilityTask = nil

        let systemIDs = hiddenSystemIDs
        let bundleHidden = hiddenSystemBundles.union(hiddenAppBundles)

        guard !systemIDs.isEmpty || !bundleHidden.isEmpty else {
            lastVisibilityBlockers = []
            visibility.invalidate()
            visibilityPhase = .off
            return
        }
        guard visibilityAvailable else {
            visibilityPhase = .failed(t("当前 macOS 版本不支持菜单栏可见性接口（需要 macOS 27）"))
            return
        }

        let blockers = visibilityBlockers()
        lastVisibilityBlockers = blockers
        guard blockers.isEmpty else {
            visibility.invalidate()
            visibilityPhase = .failed(blockers.joined(separator: "\n"))
            return
        }

        let allowedSystem = (0..<64).filter { !systemIDs.contains($0) }
        var allowedBundles = Set<String>()
        for app in NSWorkspace.shared.runningApplications {
            if let bid = app.bundleIdentifier, !bid.isEmpty {
                allowedBundles.insert(bid)
            }
        }
        allowedBundles.insert(ownBundleID)
        for target in pinnedAppBundles { allowedBundles.insert(target) }
        for target in candidates { allowedBundles.insert(target.bundleID) }
        for extra in SystemExtra.all { allowedBundles.insert(extra.bundleID) }
        allowedBundles.formUnion([
            "com.apple.controlcenter",
            "com.apple.systemuiserver",
            "com.apple.weather.menu",
            "com.apple.TextInputMenuAgent",
        ])
        allowedBundles.subtract(bundleHidden)
        allowedBundles.insert(ownBundleID)

        visibility.apply(allowedSystemItems: allowedSystem, allowedBundleIdentifiers: Array(allowedBundles))
    }

}
