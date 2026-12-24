import AppKit
import Combine
import SwiftUI

// Split out of AppModel.swift for readability; same type, same module.
extension AppModel {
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

    func scheduleAutoApply() {
        pendingApplyTask?.cancel()
        pendingApplyTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 430_000_000)
            guard !Task.isCancelled else { return }
            self?.applySpacing(force: false)
        }
    }

    func applySpacing(force: Bool) {
        pendingApplyTask?.cancel()
        pendingApplyTask = nil

        let targetSpacing = Int(spacing.rounded())
        let matchesApplied = targetSpacing == appliedSpacing
        let defaultsMatch = HostPreferences.integer(forKey: HostPreferences.spacingKey) == targetSpacing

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
                restartBundles: targetBundles
            )
            guard let self = self else { return }
            self.applyInFlight = false
            self.appliedSpacing = targetSpacing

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

}
