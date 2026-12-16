import AppKit
import Combine
import SwiftUI

enum SpacingPhase: Equatable {
    case idle
    case applying
    case applied
    case failed(String)
}

/// The single source of truth for the app: spacing preferences, the visible
/// preview values, hidden icon sets and the running-app candidates.
@MainActor
final class AppModel: ObservableObject {
    // MARK: Spacing

    @Published var spacing: Double = 0
    @Published var padding: Double = 0
    @Published private(set) var initialSpacing: Int = 0
    @Published private(set) var initialPadding: Int = 0
    @Published var autoApply: Bool = true
    @Published private(set) var appliedSpacing: Int = 0
    @Published private(set) var appliedPadding: Int = 0
    @Published private(set) var spacingPhase: SpacingPhase = .idle
    @Published private(set) var lastApplyNote: String = "拖动滑块，松开后自动应用"
    @Published private(set) var spacingExcludedBundles: Set<String> = []

    // MARK: Hidden icons

    @Published private(set) var hiddenSystemIDs: Set<Int> = []
    @Published private(set) var hiddenSystemBundles: Set<String> = []
    @Published private(set) var hiddenAppBundles: Set<String> = []
    @Published private(set) var pinnedAppBundles: Set<String> = []
    @Published private(set) var visibilityPhase: VisibilityState = .off

    // MARK: Discovered apps

    @Published private(set) var candidates: [MenuBarApp] = []
    @Published private(set) var otherApps: [MenuBarApp] = []

    // MARK: Accessibility & live inventory

    /// True once the user has granted Accessibility. Only then can we read
    /// every app's AXExtrasMenuBar and know who really owns menu bar items.
    @Published private(set) var accessibilityTrusted: Bool = AccessibilityPermission.isTrusted
    @Published private(set) var inventoryScanning: Bool = false
    /// Latest live inventory. `nil` until the first scan completes or while
    /// Accessibility is not granted.
    @Published private(set) var inventory: MenuBarInventorySnapshot?
    /// Visible result of the card's buttons. "重新检查" used to return early
    /// without changing anything when the trust state was unchanged, which
    /// made it look like a dead button.
    @Published private(set) var accessibilityFeedback: String = ""
    @Published private(set) var lastAccessibilityCheck: Date?

    let visibilityAvailable: Bool
    private let visibility: VisibilityService
    private let defaults = UserDefaults.standard

    private var pendingApplyTask: Task<Void, Never>?
    private var pendingVisibilityTask: Task<Void, Never>?
    private var applyInFlight = false
    private var launchObserver: NSObjectProtocol?
    private var terminateObserver: NSObjectProtocol?
    private var activationObserver: NSObjectProtocol?
    private var started = false
    private var knownItemCounts: [String: Int] = [:]
    /// Bundles observed as menu bar owners (or as fallback candidates). Kept
    /// across restarts so an app that is momentarily missing while it relaunches
    /// does not drop out of the spacing participant list.
    private var knownMenuBarBundles: Set<String> = []
    private var permissionTimer: Timer?
    private var pendingInventoryTask: Task<Void, Never>?
    private var inventoryGeneration = 0
    private var lastVisibilityBlockers: [String] = []

    private let ownBundleID = Bundle.main.bundleIdentifier ?? "com.zta.MenuBarStudio"

    private static let feedbackTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    init() {
        visibility = VisibilityService()
        visibilityAvailable = visibility.isAvailable
        visibility.onStateChange = { [weak self] state in
            if Thread.isMainThread {
                self?.visibilityPhase = state
            } else {
                DispatchQueue.main.async {
                    self?.visibilityPhase = state
                }
            }
        }
    }

    // MARK: Derived state

    var hiddenCount: Int {
        hiddenSystemIDs.count + hiddenSystemBundles.count + hiddenAppBundles.count
    }

    var isHidingActive: Bool { hiddenCount > 0 }

    /// True when hiding is requested but could not be activated safely; the
    /// visibility phase then carries the explanation shown in the UI.
    var isVisibilityBlocked: Bool {
        if case .failed = visibilityPhase { return true }
        return false
    }

    /// Human summary of the live inventory, shown on the hide page once
    /// Accessibility is granted.
    var inventorySummaryText: String? {
        guard accessibilityTrusted, let inventory = inventory else { return nil }
        return "已识别 \(inventory.thirdPartyAppCount) 个应用 · \(inventory.thirdPartyVisibleItemCount) 个菜单栏图标"
    }

    var pendingSpacingChange: Bool {
        Int(spacing.rounded()) != appliedSpacing || Int(padding.rounded()) != appliedPadding
    }

    var runningCandidates: [MenuBarApp] {
        candidates.filter { $0.isRunning }
    }

    /// Apps that are known (or very likely) to own NSStatusItems and therefore
    /// benefit from being relaunched when the spacing changes. Apps added
    /// manually from the picker are excluded unless they are real menu bar apps.
    private var spacingEligibleBundleIDs: Set<String> {
        var ids = knownMenuBarBundles
        if accessibilityTrusted, let inventory = inventory {
            for owner in inventory.thirdPartyOwners {
                if let bundleID = owner.bundleID { ids.insert(bundleID) }
            }
        }
        // Hidden apps disappear from the inventory; keep them in the
        // participant list so changing spacing still reaches them.
        ids.formUnion(hiddenAppBundles)
        return ids
    }

    var spacingParticipantCandidates: [MenuBarApp] {
        let eligible = spacingEligibleBundleIDs
        return runningCandidates.filter { eligible.contains($0.bundleID) }
    }

    var participatingApps: [MenuBarApp] {
        let eligible = spacingEligibleBundleIDs
        return runningCandidates.filter {
            eligible.contains($0.bundleID) && !spacingExcludedBundles.contains($0.bundleID)
        }
    }

    /// Bundle IDs that should be relaunched so they adopt the new spacing.
    var spacingRestartBundleIDs: [String] {
        participatingApps.map { $0.bundleID }
    }

    var spacingSummaryText: String {
        switch spacingPhase {
        case .applying:
            return "正在让菜单栏应用采用新间距…"
        case .applied:
            return lastApplyNote
        case .failed(let message):
            return message
        case .idle:
            if pendingSpacingChange {
                return autoApply ? "即将自动应用…" : "有未应用的更改，点击「立即应用」生效"
            }
            return "当前间距已生效"
        }
    }

    var isSpacingBusy: Bool { spacingPhase == .applying }

    var isApplied: Bool {
        !pendingSpacingChange && !isSpacingBusy
    }

    // MARK: Lifecycle

    func start() {
        guard !started else { return }
        started = true

        let current = SpacingService.readCurrent()
        // Version 1.0 exposed negative spacing values. macOS accepts them at
        // the preference level but ignores them for variable-length status
        // items, so they behaved exactly like 0. Heal any leftover value on
        // disk by writing the clamped, effective value back.
        if let raw = HostPreferences.integer(forKey: HostPreferences.spacingKey),
           raw < SpacingService.spacingRange.lowerBound || raw > SpacingService.spacingRange.upperBound {
            HostPreferences.setInteger(current.spacing, forKey: HostPreferences.spacingKey)
        }
        if let raw = HostPreferences.integer(forKey: HostPreferences.paddingKey),
           raw < SpacingService.paddingRange.lowerBound || raw > SpacingService.paddingRange.upperBound {
            HostPreferences.setInteger(current.padding, forKey: HostPreferences.paddingKey)
        }
        spacing = Double(current.spacing)
        padding = Double(current.padding)
        appliedSpacing = current.spacing
        appliedPadding = current.padding

        if defaults.object(forKey: "initialSpacing") != nil,
           defaults.object(forKey: "initialPadding") != nil {
            initialSpacing = defaults.integer(forKey: "initialSpacing")
            initialPadding = defaults.integer(forKey: "initialPadding")
            let clampedInitialSpacing = min(
                max(initialSpacing, SpacingService.spacingRange.lowerBound),
                SpacingService.spacingRange.upperBound
            )
            let clampedInitialPadding = min(
                max(initialPadding, SpacingService.paddingRange.lowerBound),
                SpacingService.paddingRange.upperBound
            )
            if clampedInitialSpacing != initialSpacing {
                initialSpacing = clampedInitialSpacing
                defaults.set(initialSpacing, forKey: "initialSpacing")
            }
            if clampedInitialPadding != initialPadding {
                initialPadding = clampedInitialPadding
                defaults.set(initialPadding, forKey: "initialPadding")
            }
        } else {
            initialSpacing = current.spacing
            initialPadding = current.padding
            defaults.set(initialSpacing, forKey: "initialSpacing")
            defaults.set(initialPadding, forKey: "initialPadding")
        }

        if defaults.object(forKey: "autoApply") != nil {
            autoApply = defaults.bool(forKey: "autoApply")
        }
        hiddenSystemIDs = Set(defaults.array(forKey: "hiddenSystemIDs") as? [Int] ?? [])
        hiddenSystemBundles = Set(defaults.stringArray(forKey: "hiddenSystemBundles") ?? [])
        hiddenAppBundles = Set(defaults.stringArray(forKey: "hiddenAppBundles") ?? [])
        pinnedAppBundles = Set(defaults.stringArray(forKey: "pinnedAppBundles") ?? [])
        spacingExcludedBundles = Set(defaults.stringArray(forKey: "spacingExcludedBundles") ?? [])
        if let stored = defaults.dictionary(forKey: "knownItemCounts") as? [String: Int] {
            knownItemCounts = stored
        }
        knownMenuBarBundles = Set(defaults.stringArray(forKey: "knownMenuBarBundles") ?? [])

        accessibilityTrusted = AccessibilityPermission.isTrusted
        refreshCandidates()
        if accessibilityTrusted {
            refreshInventory()
        }

        // The user may flip the Accessibility switch in System Settings while
        // this app keeps running. Polling the cheap trust check lets the UI
        // and the inventory come alive as soon as permission is granted.
        let timer = Timer(timeInterval: 1.5, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.checkAccessibilityStatus()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        permissionTimer = timer

        launchObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.workspaceChanged()
        }
        terminateObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didTerminateApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.workspaceChanged()
        }
        activationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.handleAppBecameActive()
            }
        }

        if isHidingActive {
            scheduleVisibilityApply(delay: 650_000_000)
            lastApplyNote = "拖动滑块，松开后自动应用"
        }
        if isSpacingBusy {
            spacingPhase = .idle
        }
    }

    func shutdown() {
        pendingApplyTask?.cancel()
        pendingVisibilityTask?.cancel()
        pendingInventoryTask?.cancel()
        permissionTimer?.invalidate()
        permissionTimer = nil
        if let launchObserver = launchObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(launchObserver)
        }
        if let terminateObserver = terminateObserver {
            NSWorkspace.shared.notificationCenter.removeObserver(terminateObserver)
        }
        if let activationObserver = activationObserver {
            NotificationCenter.default.removeObserver(activationObserver)
        }
        persistAll()
        visibility.invalidate()
    }

    // MARK: Candidate discovery & inventory

    func refreshCandidates() {
        let running = NSWorkspace.shared.runningApplications
        if !accessibilityTrusted {
            let fallback = MenuBarAppDetector.fallbackBundleIDs(running: running, ownBundleID: ownBundleID)
            let before = knownMenuBarBundles
            knownMenuBarBundles.formUnion(fallback)
            if knownMenuBarBundles != before {
                defaults.set(knownMenuBarBundles.sorted(), forKey: "knownMenuBarBundles")
            }
        }
        let apps = MenuBarAppDetector.candidateApps(
            running: running,
            pinned: pinnedAppBundles,
            hidden: hiddenAppBundles,
            ownBundleID: ownBundleID,
            inventory: inventory,
            accessibilityTrusted: accessibilityTrusted,
            knownCounts: knownItemCounts,
            knownBundles: knownMenuBarBundles
        )
        candidates = apps
        let ids = Set(apps.map { $0.bundleID })
        otherApps = MenuBarAppDetector.otherRunningApps(running: running, excluding: ids, ownBundleID: ownBundleID)
    }

    private func workspaceChanged() {
        refreshCandidates()
        if accessibilityTrusted {
            scheduleInventoryRefresh()
            if isHidingActive {
                // Allow a newly launched app quickly; the scan below adds any
                // safety blocker it discovers.
                scheduleVisibilityApply(delay: 320_000_000)
            }
        } else if isHidingActive {
            scheduleVisibilityApply(delay: 260_000_000)
        }
    }

    // MARK: Accessibility & live inventory

    /// Primary card action. macOS 27.3 no longer shows the old system prompt
    /// and does not add the app to the permission list by itself, so opening
    /// the right pane (plus registering the request so the app can appear
    /// under “Recently Requested”) is what actually lets the user grant it.
    /// A visible note confirms that the click did something.
    func beginAccessibilityGrantFlow() {
        AccessibilityPermission.beginGrantFlow()
        lastAccessibilityCheck = Date()
        accessibilityFeedback = "已打开「系统与 App 保护覆盖」页面。请按上方步骤点「+」添加「菜单栏工坊」，并选择「覆盖系统保护 / Override System Protections」。完成后回到本窗口，约 1–2 秒自动识别。"
    }

    func openAccessibilitySettings() {
        AccessibilityPermission.openSettings()
    }

    /// The "Re-check" button must never look dead: it always updates a visible
    /// note with the result and the time of the check, and refreshes the
    /// inventory when access was granted.
    func recheckAccessibility() {
        let trusted = AccessibilityPermission.isTrusted
        lastAccessibilityCheck = Date()
        if trusted {
            if !accessibilityTrusted {
                accessibilityTrusted = true
                accessibilityFeedback = "已检测到授权，正在读取这台 Mac 的菜单栏清单…"
                refreshInventory()
                if isHidingActive { scheduleVisibilityApply() }
            } else {
                accessibilityFeedback = "已授权（\(Self.feedbackTimeFormatter.string(from: Date())) 检查）。"
                refreshInventory()
            }
        } else {
            if accessibilityTrusted {
                accessibilityTrusted = false
                resetInventoryForUntrusted()
            }
            accessibilityFeedback = notTrustedFeedback()
        }
    }

    /// Called by the permission timer and when the app becomes active again.
    /// Grants take effect without restarting the app: trust flips, the
    /// inventory scans, candidates refresh.
    func checkAccessibilityStatus() {
        let trusted = AccessibilityPermission.isTrusted
        guard trusted != accessibilityTrusted else { return }
        accessibilityTrusted = trusted
        if trusted {
            accessibilityFeedback = "已检测到授权，正在读取这台 Mac 的菜单栏清单…"
            refreshInventory()
            if isHidingActive { scheduleVisibilityApply() }
        } else {
            accessibilityFeedback = "授权已失效；已回到推测模式。需要重新授权时请点「打开授权设置…」。"
            resetInventoryForUntrusted()
        }
    }

    private func resetInventoryForUntrusted() {
        inventoryGeneration += 1
        pendingInventoryTask?.cancel()
        pendingInventoryTask = nil
        inventoryScanning = false
        inventory = nil
        refreshCandidates()
        if isHidingActive { scheduleVisibilityApply() }
    }

    private func handleAppBecameActive() {
        let wasTrusted = accessibilityTrusted
        checkAccessibilityStatus()
        if accessibilityTrusted {
            if !wasTrusted { return }
            if inventory == nil && !inventoryScanning { refreshInventory() }
        } else if lastAccessibilityCheck != nil {
            // The user came back from System Settings; show a fresh result.
            lastAccessibilityCheck = Date()
            accessibilityFeedback = notTrustedFeedback()
        }
    }

    private func notTrustedFeedback() -> String {
        "尚未检测到授权（\(Self.feedbackTimeFormatter.string(from: Date())) 检查）。请在「隐私与安全性 → 系统与 App 保护覆盖」中点「+」添加「菜单栏工坊」，并在弹窗中选择「覆盖系统保护」；若误点了「选择 Apps」，请用「−」移除后重新添加。完成后会自动识别，也可再点「重新检查」。"
    }

    private func scheduleInventoryRefresh(delay: UInt64 = 450_000_000) {
        guard accessibilityTrusted else { return }
        pendingInventoryTask?.cancel()
        pendingInventoryTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: delay)
            guard !Task.isCancelled else { return }
            self?.refreshInventory()
        }
    }

    /// Scans every running app's AXExtrasMenuBar on a background queue. The
    /// inventory is the single source of truth for which apps own menu bar
    /// items, how many each publishes, and which apps macOS would hide even
    /// when they are on the allow-list.
    func refreshInventory() {
        guard accessibilityTrusted else { return }
        let descriptors = MenuBarInventory.descriptors(from: NSWorkspace.shared.runningApplications)
        inventoryGeneration += 1
        let generation = inventoryGeneration
        inventoryScanning = true

        DispatchQueue.global(qos: .userInitiated).async { [weak self] in
            let snapshot = MenuBarInventory.scan(descriptors: descriptors)
            DispatchQueue.main.async {
                guard let self = self, generation == self.inventoryGeneration else { return }
                self.inventory = snapshot
                self.inventoryScanning = false
                var knownChanged = false
                let ownerIDs = Set(snapshot.thirdPartyOwners.compactMap { $0.bundleID })
                let unreadableIDs = Set(snapshot.unreadableApps.compactMap { $0.bundleID })
                for bundleID in ownerIDs {
                    if self.knownMenuBarBundles.insert(bundleID).inserted { knownChanged = true }
                }
                // Drop apps that are running, readable, and no longer publish
                // any menu bar item. Keep hidden apps: their items are absent
                // from the inventory only because we are hiding them.
                // Only prune after a scan that actually found menu bar owners;
                // an empty snapshot more likely means the scan was unavailable.
                if !snapshot.owners.isEmpty {
                    let runningIDs = Set(NSWorkspace.shared.runningApplications.compactMap { $0.bundleIdentifier })
                    for bundleID in self.knownMenuBarBundles
                    where runningIDs.contains(bundleID)
                        && !ownerIDs.contains(bundleID)
                        && !unreadableIDs.contains(bundleID)
                        && !self.hiddenAppBundles.contains(bundleID)
                        && !self.pinnedAppBundles.contains(bundleID) {
                        self.knownMenuBarBundles.remove(bundleID)
                        knownChanged = true
                    }
                }
                if knownChanged {
                    self.defaults.set(self.knownMenuBarBundles.sorted(), forKey: "knownMenuBarBundles")
                }
                for owner in snapshot.owners where !owner.isSystemOwner {
                    guard let bundleID = owner.bundleID else { continue }
                    let total = snapshot.thirdPartyOwners
                        .filter { $0.bundleID == bundleID }
                        .reduce(0) { $0 + $1.itemCount }
                    self.knownItemCounts[bundleID] = total
                }
                self.defaults.set(self.knownItemCounts, forKey: "knownItemCounts")
                self.refreshCandidates()
                let blockers = self.visibilityBlockers()
                if self.isHidingActive && blockers != self.lastVisibilityBlockers {
                    self.scheduleVisibilityApply(delay: 80_000_000)
                }
            }
        }
    }

    // MARK: Spacing actions

    func setSpacing(_ value: Double) {
        let clamped = min(
            max(value.rounded(), Double(SpacingService.spacingRange.lowerBound)),
            Double(SpacingService.spacingRange.upperBound)
        )
        guard clamped != spacing else { return }
        spacing = clamped
        spacingPhase = .idle
        if !pendingSpacingChange {
            pendingApplyTask?.cancel()
            spacingPhase = .applied
            return
        }
        if autoApply {
            scheduleAutoApply()
        }
    }

    func setPadding(_ value: Double) {
        let clamped = min(
            max(value.rounded(), Double(SpacingService.paddingRange.lowerBound)),
            Double(SpacingService.paddingRange.upperBound)
        )
        guard clamped != padding else { return }
        padding = clamped
        spacingPhase = .idle
        if !pendingSpacingChange {
            pendingApplyTask?.cancel()
            spacingPhase = .applied
            return
        }
        if autoApply {
            scheduleAutoApply()
        }
    }

    /// Called when the user releases a slider. Applies immediately instead of
    /// waiting for the debounce timer.
    func endSliderEditing() {
        guard autoApply else { return }
        pendingApplyTask?.cancel()
        if pendingSpacingChange || spacingPhase == .idle {
            applySpacing(force: false)
        }
    }

    func toggleAutoApply(_ enabled: Bool) {
        autoApply = enabled
        defaults.set(enabled, forKey: "autoApply")
        if enabled {
            if pendingSpacingChange {
                pendingApplyTask?.cancel()
                applySpacing(force: false)
            }
        } else {
            pendingApplyTask?.cancel()
            if pendingSpacingChange {
                spacingPhase = .idle
            }
        }
    }

    func applySpacingNow() {
        pendingApplyTask?.cancel()
        applySpacing(force: true)
    }

    func resetSpacingToInitial() {
        spacing = Double(initialSpacing)
        padding = Double(initialPadding)
        spacingPhase = .idle
        pendingApplyTask?.cancel()
        if autoApply {
            applySpacing(force: true)
        } else if pendingSpacingChange {
            spacingPhase = .idle
        } else {
            spacingPhase = .applied
            lastApplyNote = "已是初始间距"
        }
    }

    func toggleSpacingParticipation(for bundleID: String) {
        if spacingExcludedBundles.contains(bundleID) {
            spacingExcludedBundles.remove(bundleID)
        } else {
            spacingExcludedBundles.insert(bundleID)
        }
        persistAll()
    }

    private func scheduleAutoApply() {
        pendingApplyTask?.cancel()
        pendingApplyTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 430_000_000)
            guard !Task.isCancelled else { return }
            self?.applySpacing(force: false)
        }
    }

    private func applySpacing(force: Bool) {
        pendingApplyTask?.cancel()
        pendingApplyTask = nil

        let targetSpacing = Int(spacing.rounded())
        let targetPadding = Int(padding.rounded())
        let matchesApplied = targetSpacing == appliedSpacing && targetPadding == appliedPadding
        let defaultsMatch = HostPreferences.integer(forKey: HostPreferences.spacingKey) == targetSpacing
            && HostPreferences.integer(forKey: HostPreferences.paddingKey) == targetPadding

        if !force && matchesApplied && defaultsMatch {
            spacingPhase = .applied
            lastApplyNote = "当前间距已生效"
            return
        }
        if applyInFlight { return }

        applyInFlight = true
        spacingPhase = .applying
        lastApplyNote = "正在应用…"

        let targetBundles = spacingRestartBundleIDs

        Task { @MainActor [weak self] in
            let result = await SpacingService.apply(
                spacing: targetSpacing,
                padding: targetPadding,
                restartBundles: targetBundles
            )
            guard let self = self else { return }
            self.applyInFlight = false
            self.appliedSpacing = targetSpacing
            self.appliedPadding = targetPadding

            if result.failed.isEmpty {
                self.spacingPhase = .applied
                if result.restarted.isEmpty {
                    self.lastApplyNote = result.skipped.count == targetBundles.count && !targetBundles.isEmpty
                        ? "已保存设置，应用下次启动时生效"
                        : "已保存设置 · 当前没有需要重启的菜单栏应用"
                } else {
                    self.lastApplyNote = "已应用到 \(result.restarted.count) 个应用 · 用时 \(String(format: "%.1f", result.duration)) 秒"
                }
            } else {
                self.spacingPhase = .failed("已写入设置，但 \(result.failed.count) 个应用未能自动重启")
                self.lastApplyNote = "可手动重新打开这些应用，或在下次调节时重试"
            }

            if self.pendingSpacingChange {
                if self.autoApply {
                    self.scheduleAutoApply()
                } else {
                    self.spacingPhase = .idle
                }
            }
        }
    }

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
        hiddenSystemIDs.removeAll()
        hiddenSystemBundles.removeAll()
        hiddenAppBundles.removeAll()
        persistAll()
        pendingVisibilityTask?.cancel()
        pendingVisibilityTask = nil
        applyVisibilityNow()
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
    private func visibilityBlockers() -> [String] {
        var blockers: [String] = []
        let bundleHidden = hiddenSystemBundles.union(hiddenAppBundles)

        if MenuBarInventory.isOutsideApplications(Bundle.main.bundleURL) {
            blockers.append("「菜单栏工坊」当前不在 Applications 文件夹中。隐藏生效时 macOS 会把应用自己的菜单栏图标也一起隐藏，请先把它移到「应用程序」文件夹并重新打开。")
        }

        guard accessibilityTrusted, let inventory = inventory else {
            return blockers
        }

        if inventory.unnameableItemCount > 0 {
            let names = Array(inventory.unnameableProcessNames.prefix(3)).joined(separator: "、")
            blockers.append("发现 \(inventory.unnameableItemCount) 个无法识别所属应用的菜单栏图标（\(names)）。它们无法被允许保留，为避免误隐藏，已暂停隐藏；退出这些进程后会自动重试。")
        }

        let visibleOutside = inventory.owners.filter { owner in
            guard !owner.isSystemOwner,
                  let bundleID = owner.bundleID,
                  !bundleHidden.contains(bundleID) else { return false }
            return owner.runsOutsideApplicationsFolder
        }
        if !visibleOutside.isEmpty {
            let names = visibleOutside.map { $0.name }.joined(separator: "、")
            blockers.append("这些应用不在 Applications 文件夹中：\(names)。macOS 在隐藏生效时会强制隐藏它们。请把它们移到「应用程序」后重新打开，或先将它们设为隐藏。")
        }

        let unreadableOutside = inventory.unreadableApps.filter { owner in
            guard !owner.isSystemOwner,
                  let bundleID = owner.bundleID,
                  !bundleHidden.contains(bundleID) else { return false }
            return owner.runsOutsideApplicationsFolder
        }
        if !unreadableOutside.isEmpty {
            let names = unreadableOutside.map { $0.name }.joined(separator: "、")
            blockers.append("无法读取这些应用的菜单栏内容，且它们不在 Applications 文件夹中：\(names)。为避免误隐藏，已暂停隐藏；请退出它们或授予其辅助功能访问后重试。")
        }

        return blockers
    }

    private func scheduleVisibilityApply(delay: UInt64 = 140_000_000) {
        pendingVisibilityTask?.cancel()
        pendingVisibilityTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: delay)
            guard !Task.isCancelled else { return }
            self?.applyVisibilityNow()
        }
    }

    private func applyVisibilityNow() {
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
            visibilityPhase = .failed("当前 macOS 版本不支持菜单栏可见性接口（需要 macOS 27）")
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

    // MARK: Persistence

    private func persistAll() {
        defaults.set(spacingExcludedBundles.sorted(), forKey: "spacingExcludedBundles")
        defaults.set(knownMenuBarBundles.sorted(), forKey: "knownMenuBarBundles")
        defaults.set(hiddenSystemIDs.sorted(), forKey: "hiddenSystemIDs")
        defaults.set(hiddenSystemBundles.sorted(), forKey: "hiddenSystemBundles")
        defaults.set(hiddenAppBundles.sorted(), forKey: "hiddenAppBundles")
        defaults.set(pinnedAppBundles.sorted(), forKey: "pinnedAppBundles")
        defaults.set(autoApply, forKey: "autoApply")
    }
}
