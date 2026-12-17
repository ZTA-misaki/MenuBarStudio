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
    /// The selected sidebar page (spacing / hide / about).
    @Published var currentTab: AppTab = .spacing

    // MARK: Spacing

    @Published var spacing: Double = 0
    @Published var padding: Double = 0
    @Published private(set) var initialSpacing: Int = 0
    @Published private(set) var initialPadding: Int = 0
    @Published var autoApply: Bool = true
    @Published private(set) var appliedSpacing: Int = 0
    @Published private(set) var appliedPadding: Int = 0
    @Published private(set) var spacingPhase: SpacingPhase = .idle
    private var applyNote: SpacingApplyNote = .hint
    @Published private(set) var spacingExcludedBundles: Set<String> = []

    // MARK: Hidden icons

    @Published private(set) var hiddenSystemIDs: Set<Int> = []
    @Published private(set) var hiddenSystemBundles: Set<String> = []
    @Published private(set) var hiddenAppBundles: Set<String> = []
    @Published private(set) var pinnedAppBundles: Set<String> = []
    @Published private(set) var visibilityPhase: VisibilityState = .off
    /// Experimental macOS 14–26 hiding via an expanded separator status item.
    /// Only meaningful when `isLegacyHidingAvailable` is true.
    @Published private(set) var legacyDividerActive: Bool = false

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
    @Published private(set) var accessibilityFeedback: AccessibilityFeedback = .none
    @Published private(set) var lastAccessibilityCheck: Date?

    /// OS profile captured once at launch. Selects the permission flow and
    /// tells the UI whether macOS 27-only hiding is expected to work.
    let compatibility: SystemCompatibility
    let visibilityAvailable: Bool
    private let visibility: VisibilityService
    private let legacyDivider = LegacyDividerHider()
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

    private var applyNoteText: String {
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
    func checkAccessibilityStatus() {
        let trusted = AccessibilityPermission.isTrusted
        guard trusted != accessibilityTrusted else { return }
        accessibilityTrusted = trusted
        if trusted {
            accessibilityFeedback = .scanning
            refreshInventory()
            if isHidingActive { scheduleVisibilityApply() }
        } else {
            accessibilityFeedback = .revoked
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
            applyNote = .initial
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
            applyNote = .current
            return
        }
        if applyInFlight { return }

        applyInFlight = true
        spacingPhase = .applying
        applyNote = .applying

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
                    self.applyNote = result.skipped.count == targetBundles.count && !targetBundles.isEmpty
                        ? .savedForNextLaunch
                        : .savedNoApps
                } else {
                    self.applyNote = .restarted(count: result.restarted.count, duration: result.duration)
                }
            } else {
                self.spacingPhase = .failed(result.failed.count)
                self.applyNote = .manualRetry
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
    private func visibilityBlockers() -> [String] {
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
