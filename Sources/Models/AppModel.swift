import AppKit
import Combine
import SwiftUI

enum SpacingPhase: Equatable {
    case idle
    case applying
    case applied
    /// Number of apps that could not be relaunched.
    case failed(Int)
}

/// Result of the last spacing apply, kept structured so the summary can be
/// rendered in whichever language is active now rather than the language that
/// was active when the apply finished.
enum SpacingApplyNote: Equatable {
    case hint
    case current
    case initial
    case applying
    case restarted(count: Int, duration: Double)
    case savedForNextLaunch
    case savedNoApps
    case manualRetry
}

/// Visible state of the Accessibility permission card. Text is derived from
/// this and the current `language`, so switching language re-renders feedback
/// that was produced before the switch.
enum AccessibilityFeedback: Equatable {
    case none
    case settingsOpened
    case scanning
    case grantedCheck(Date)
    case notTrusted(Date)
    case revoked
}

/// The single source of truth for the app: spacing preferences, the visible
/// preview values, hidden icon sets and the running-app candidates.
@MainActor
final class AppModel: ObservableObject {
    // MARK: Language & navigation

    /// Interface language. Changing it is immediate: all views rebuild via
    /// `.id(model.language)` in RootView and all dynamic notes are derived from
    /// the current language instead of stored as fixed strings.
    @Published var language: AppLanguage = .zhHans

    // MARK: Spacing

    @Published var spacing: Double = 0
    @Published var initialSpacing: Int = 0
    @Published var autoApply: Bool = true
    @Published var appliedSpacing: Int = 0
    @Published var spacingPhase: SpacingPhase = .idle
    var applyNote: SpacingApplyNote = .hint
    @Published var spacingExcludedBundles: Set<String> = []

    // MARK: Hidden icons

    @Published var hiddenSystemIDs: Set<Int> = []
    @Published var hiddenSystemBundles: Set<String> = []
    @Published var hiddenAppBundles: Set<String> = []
    @Published var pinnedAppBundles: Set<String> = []
    @Published var visibilityPhase: VisibilityState = .off
    /// Experimental macOS 14–26 hiding via an expanded separator status item.
    /// Only meaningful when `isLegacyHidingAvailable` is true.
    @Published var legacyDividerActive: Bool = false

    // MARK: Discovered apps

    @Published var candidates: [MenuBarApp] = []
    @Published var otherApps: [MenuBarApp] = []

    // MARK: Accessibility & live inventory

    /// True once the user has granted Accessibility. Only then can we read
    /// every app's AXExtrasMenuBar and know who really owns menu bar items.
    @Published var accessibilityTrusted: Bool = AccessibilityPermission.isTrusted
    @Published var inventoryScanning: Bool = false
    /// Latest live inventory. `nil` until the first scan completes or while
    /// Accessibility is not granted.
    @Published var inventory: MenuBarInventorySnapshot?
    /// Visible result of the card's buttons. "重新检查" used to return early
    /// without changing anything when the trust state was unchanged, which
    /// made it look like a dead button.
    @Published var accessibilityFeedback: AccessibilityFeedback = .none
    @Published var lastAccessibilityCheck: Date?

    /// OS profile captured once at launch. Selects the permission flow and
    /// tells the UI whether macOS 27-only hiding is expected to work.
    let compatibility: SystemCompatibility
    let visibilityAvailable: Bool
    let visibility: VisibilityService
    let legacyDivider = LegacyDividerHider()
    let defaults = UserDefaults.standard

    var pendingApplyTask: Task<Void, Never>?
    var pendingVisibilityTask: Task<Void, Never>?
    var applyInFlight = false
    var launchObserver: NSObjectProtocol?
    var terminateObserver: NSObjectProtocol?
    var activationObserver: NSObjectProtocol?
    var started = false
    var knownItemCounts: [String: Int] = [:]
    /// Bundles observed as menu bar owners (or as fallback candidates). Kept
    /// across restarts so an app that is momentarily missing while it relaunches
    /// does not drop out of the spacing participant list.
    var knownMenuBarBundles: Set<String> = []
    var permissionTimer: Timer?
    var pendingInventoryTask: Task<Void, Never>?
    var inventoryGeneration = 0
    var lastVisibilityBlockers: [String] = []

    let ownBundleID = Bundle.main.bundleIdentifier ?? "com.zta.MenuBarStudio"

    static let feedbackTimeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    init() {
        compatibility = SystemCompatibility.current()
        visibility = VisibilityService()
        // The native restriction only exists on macOS 27+. Requiring the OS
        // profile as well as the runtime probe keeps QA overrides (for example
        // simulating 26.6 on a 27.3 Mac) faithful and avoids calling the
        // framework on a system that would not have it.
        visibilityAvailable = compatibility.supportsHiding && visibility.isAvailable
        if let raw = UserDefaults.standard.string(forKey: "appLanguage"),
           let stored = AppLanguage(rawValue: raw) {
            language = stored
        } else {
            language = AppLanguage.defaultLanguage()
        }
        L10n.current = language
        visibility.onStateChange = { [weak self] state in
            let mapped: VisibilityState
            if case .failed(let message) = state {
                mapped = .failed(L10n.t(message, language: self?.language ?? L10n.current))
            } else {
                mapped = state
            }
            if Thread.isMainThread {
                self?.visibilityPhase = mapped
            } else {
                DispatchQueue.main.async {
                    self?.visibilityPhase = mapped
                }
            }
        }
    }

    // MARK: Localization helpers

    /// Localized string for the current interface language.
    func t(_ key: String) -> String {
        L10n.t(key, language: language)
    }

    /// Localized format string with positional arguments.
    func tf(_ key: String, _ args: CVarArg...) -> String {
        let format = L10n.t(key, language: language)
        guard !args.isEmpty else { return format }
        return String(format: format, locale: Locale(identifier: language.localeIdentifier), arguments: args)
    }

    /// Switches the interface language and persists it. Dynamic state
    /// (hiding blockers, permission feedback, apply notes) is derived from
    /// `language`, so the whole window updates in place without a restart.
    func setLanguage(_ newLanguage: AppLanguage) {
        guard newLanguage != language else { return }
        L10n.current = newLanguage
        language = newLanguage
        defaults.set(newLanguage.rawValue, forKey: "appLanguage")
        NotificationCenter.default.post(name: .appLanguageDidChange, object: nil)
        if isHidingActive {
            // Recomputes blocker messages (and any apply error) in the new
            // language. When hiding is healthy this re-activates quickly.
            applyVisibilityNow()
        }
    }

    // MARK: Derived state

    var hiddenCount: Int {
        hiddenSystemIDs.count + hiddenSystemBundles.count + hiddenAppBundles.count
    }

    /// Hiding is only "active" when the macOS 27 visibility restriction is
    /// actually available. On older systems persisted selections are kept
    /// untouched but never applied, and the UI explains why.
    var isHidingActive: Bool { visibilityAvailable && hiddenCount > 0 }

    /// Best hiding implementation for this launch. The native framework is
    /// probed at runtime on every launch, so a macOS update that changes or
    /// removes it selects the experimental divider fallback instead of leaving
    /// the app broken; no reinstall is needed.
    var hidingBackend: HidingBackend {
        if visibilityAvailable { return .nativeVisibility }
        if compatibility.allowsLegacyDividerFallback { return .dividerFallback }
        return .unavailable
    }

    /// macOS 14–26 (or a future system whose native framework is missing) can
    /// use the expanded-separator section hide.
    var isLegacyHidingAvailable: Bool { hidingBackend == .dividerFallback }

    /// True while the legacy separator is expanded and pushing icons off-screen.
    var isLegacyHidingActive: Bool { isLegacyHidingAvailable && legacyDividerActive }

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
        return tf("已识别 %1$d 个应用 · %2$d 个菜单栏图标", inventory.thirdPartyAppCount, inventory.thirdPartyVisibleItemCount)
    }

    var pendingSpacingChange: Bool {
        Int(spacing.rounded()) != appliedSpacing
    }

    var runningCandidates: [MenuBarApp] {
        candidates.filter { $0.isRunning }
    }

    /// Apps that are known (or very likely) to own NSStatusItems and therefore
    /// benefit from being relaunched when the spacing changes. Apps added
    /// manually from the picker are excluded unless they are real menu bar apps.
    var spacingEligibleBundleIDs: Set<String> {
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
            return t("正在让菜单栏应用采用新间距…")
        case .applied:
            return applyNoteText
        case .failed(let count):
            return tf("已写入设置，但 %1$d 个应用未能自动重启", count)
        case .idle:
            if pendingSpacingChange {
                return autoApply ? t("即将自动应用…") : t("有未应用的更改，点击「立即应用」生效")
            }
            return t("当前间距已生效")
        }
    }

    var applyNoteText: String {
        switch applyNote {
        case .hint: return t("拖动滑块，松开后自动应用")
        case .current: return t("当前间距已生效")
        case .initial: return t("已是初始间距")
        case .applying: return t("正在应用…")
        case .restarted(let count, let duration):
            return tf("已应用到 %1$d 个应用 · 用时 %2$@ 秒", count, String(format: "%.1f", duration))
        case .savedForNextLaunch: return t("已保存设置，应用下次启动时生效")
        case .savedNoApps: return t("已保存设置 · 当前没有需要重启的菜单栏应用")
        case .manualRetry: return t("可手动重新打开这些应用，或在下次调节时重试")
        }
    }

    /// Derived text for the permission card's feedback line. Never stored as
    /// a fixed string, so changing language re-renders the same state in the
    /// new language.
    var accessibilityFeedbackText: String {
        switch accessibilityFeedback {
        case .none:
            return ""
        case .settingsOpened:
            return t("已打开设置页，请按上方步骤操作。")
        case .scanning:
            return t("已检测到授权，正在读取这台 Mac 的菜单栏清单…")
        case .grantedCheck(let date):
            return tf("已授权（%1$@ 检查）。", Self.feedbackTimeFormatter.string(from: date))
        case .notTrusted(let date):
            return tf("尚未检测到授权（%1$@ 检查）· 请按上方步骤操作。", Self.feedbackTimeFormatter.string(from: date))
        case .revoked:
            return t("授权已失效；已回到推测模式。需要重新授权时请点「打开授权设置…」。")
        }
    }

    var hasAccessibilityFeedback: Bool {
        accessibilityFeedback != .none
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
        // 1.4.0 and earlier exposed an ineffective "选中边距 / Selection Padding"
        // slider that wrote NSStatusItemSelectionPadding. The control is gone;
        // remove the leftover host preference and stored baseline so macOS's
        // own default applies again instead of keeping invisible legacy state.
        HostPreferences.remove(key: HostPreferences.legacyPaddingKey)
        defaults.removeObject(forKey: "initialPadding")

        // Version 1.0 exposed negative spacing values. macOS accepts them at
        // the preference level but ignores them for variable-length status
        // items, so they behaved exactly like 0. Heal any leftover value on
        // disk by writing the clamped, effective value back.
        if let raw = HostPreferences.integer(forKey: HostPreferences.spacingKey),
           raw < SpacingService.spacingRange.lowerBound || raw > SpacingService.spacingRange.upperBound {
            HostPreferences.setInteger(current.spacing, forKey: HostPreferences.spacingKey)
        }
        spacing = Double(current.spacing)
        appliedSpacing = current.spacing

        if defaults.object(forKey: "initialSpacing") != nil {
            initialSpacing = defaults.integer(forKey: "initialSpacing")
            let clampedInitialSpacing = min(
                max(initialSpacing, SpacingService.spacingRange.lowerBound),
                SpacingService.spacingRange.upperBound
            )
            if clampedInitialSpacing != initialSpacing {
                initialSpacing = clampedInitialSpacing
                defaults.set(initialSpacing, forKey: "initialSpacing")
            }
        } else {
            initialSpacing = current.spacing
            defaults.set(initialSpacing, forKey: "initialSpacing")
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
        if isLegacyHidingAvailable, defaults.bool(forKey: "legacyDividerHidden") {
            legacyDividerActive = true
            legacyDivider.setActive(true)
        } else if !isLegacyHidingAvailable {
            defaults.set(false, forKey: "legacyDividerHidden")
        }

        accessibilityTrusted = AccessibilityPermission.isTrusted
        refreshCandidates()
        if accessibilityTrusted {
            refreshInventory()
        }

        schedulePermissionTimer()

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
            applyNote = .hint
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
        legacyDivider.removeDivider()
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

    func workspaceChanged() {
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
    /// and does not add the app to the permission list by itself, so on 27.3+
    /// this opens the right pane directly (no prompt API). On macOS 14–27.2 the
    /// prompt API is still supported and is used by AccessibilityPermission to
    /// register the app before opening the matching pane.
    /// A visible note confirms that the click did something.
    func beginAccessibilityGrantFlow() {
        AccessibilityPermission.beginGrantFlow(for: compatibility.permissionFlow)
        lastAccessibilityCheck = Date()
        accessibilityFeedback = .settingsOpened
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
                accessibilityFeedback = .scanning
                refreshInventory()
                if isHidingActive { scheduleVisibilityApply() }
            } else {
                accessibilityFeedback = .grantedCheck(Date())
                refreshInventory()
            }
        } else {
            if accessibilityTrusted {
                accessibilityTrusted = false
                resetInventoryForUntrusted()
            }
            accessibilityFeedback = .notTrusted(Date())
        }
    }

    /// Called by the permission timer and when the app becomes active again.
    /// Grants take effect without restarting the app: trust flips, the
    /// inventory scans, candidates refresh.
    /// The user may flip the Accessibility switch in System Settings while
    /// this app keeps running. Poll fast while untrusted so the UI comes
    /// alive as soon as permission is granted; once trusted, a slow poll is
    /// enough to notice revocation.
    func schedulePermissionTimer() {
        permissionTimer?.invalidate()
        let interval: TimeInterval = accessibilityTrusted ? 10 : 1.5
        let timer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.checkAccessibilityStatus()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        permissionTimer = timer
    }

    func checkAccessibilityStatus() {
        let trusted = AccessibilityPermission.isTrusted
        guard trusted != accessibilityTrusted else { return }
        accessibilityTrusted = trusted
        schedulePermissionTimer()
        if trusted {
            accessibilityFeedback = .scanning
            refreshInventory()
            if isHidingActive { scheduleVisibilityApply() }
        } else {
            accessibilityFeedback = .revoked
            resetInventoryForUntrusted()
        }
    }

    func resetInventoryForUntrusted() {
        inventoryGeneration += 1
        pendingInventoryTask?.cancel()
        pendingInventoryTask = nil
        inventoryScanning = false
        inventory = nil
        refreshCandidates()
        if isHidingActive { scheduleVisibilityApply() }
    }

    func handleAppBecameActive() {
        let wasTrusted = accessibilityTrusted
        checkAccessibilityStatus()
        if accessibilityTrusted {
            if !wasTrusted { return }
            if inventory == nil && !inventoryScanning { refreshInventory() }
        } else if let lastCheck = lastAccessibilityCheck {
            // Keep the "opened the page" confirmation visible when the
            // didBecomeActive notification is just the window activation from
            // that very click. A later return from System Settings (or any
            // other activation) shows a fresh result instead.
            let justOpenedSettings = accessibilityFeedback == .settingsOpened
                && Date().timeIntervalSince(lastCheck) < 1.2
            if !justOpenedSettings {
                lastAccessibilityCheck = Date()
                accessibilityFeedback = .notTrusted(Date())
            }
        }
    }

    func scheduleInventoryRefresh(delay: UInt64 = 450_000_000) {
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

    // MARK: Persistence

    func persistAll() {
        defaults.set(spacingExcludedBundles.sorted(), forKey: "spacingExcludedBundles")
        defaults.set(knownMenuBarBundles.sorted(), forKey: "knownMenuBarBundles")
        defaults.set(hiddenSystemIDs.sorted(), forKey: "hiddenSystemIDs")
        defaults.set(hiddenSystemBundles.sorted(), forKey: "hiddenSystemBundles")
        defaults.set(hiddenAppBundles.sorted(), forKey: "hiddenAppBundles")
        defaults.set(pinnedAppBundles.sorted(), forKey: "pinnedAppBundles")
        defaults.set(autoApply, forKey: "autoApply")
    }
}
