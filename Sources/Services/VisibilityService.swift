import Foundation
import AppKit

enum VisibilityState: Equatable {
    case off
    case applying
    case active
    case failed(String)
}

/// Wraps the macOS 27 menu bar visibility restriction (the mechanism behind
/// assessment mode) that MenuBarClientCore exposes through
/// `MBAssessmentModeConfiguration` / `MBAssessmentModeAssertion`.
///
/// While an assertion is held, only the permitted apps and system items stay
/// in the menu bar. The restriction ends when the assertion is invalidated or
/// when this process exits, so quitting the app always restores every icon.
@MainActor
final class VisibilityService {
    private var activeAssertion: Any?
    private var generation: Int = 0
    private let available: Bool

    var onStateChange: ((VisibilityState) -> Void)?

    /// Always delivers on the main thread, wherever the caller runs.
    private func notify(_ state: VisibilityState) {
        if Thread.isMainThread {
            onStateChange?(state)
        } else {
            DispatchQueue.main.async { [weak self] in self?.onStateChange?(state) }
        }
    }

    init() {
        available = MBSVisibilityIsAvailable()
    }

    var isAvailable: Bool { available }

    func apply(allowedSystemItems: [Int], allowedBundleIdentifiers: [String]) {
        guard available else {
            notify(.failed("当前 macOS 版本不支持菜单栏可见性接口"))
            return
        }
        generation += 1
        let gen = generation
        notify(.applying)

        let systemItems = allowedSystemItems.map { NSNumber(value: $0) }
        MBSVisibilityActivate(systemItems, allowedBundleIdentifiers) { [weak self] assertion, error in
            // The shim may call back on any thread; all state lives on main.
            DispatchQueue.main.async { [weak self] in
            guard let self = self else {
                if let assertion = assertion { MBSVisibilityInvalidate(assertion) }
                return
            }
            guard gen == self.generation else {
                // A newer request superseded this one: release the stale assertion.
                if let assertion = assertion { MBSVisibilityInvalidate(assertion) }
                return
            }
            if let error = error {
                self.notify(.failed(error.localizedDescription))
                return
            }
            guard let assertion = assertion else {
                self.notify(.failed("菜单栏可见性接口没有返回有效结果"))
                return
            }
            if let old = self.activeAssertion {
                MBSVisibilityInvalidate(old)
            }
            self.activeAssertion = assertion
            self.notify(.active)
            }
        }
    }

    /// Drops the restriction. macOS restores every icon as soon as the
    /// assertion is invalidated.
    func invalidate() {
        generation += 1
        if let old = activeAssertion {
            activeAssertion = nil
            MBSVisibilityInvalidate(old)
        }
        notify(.off)
    }
}
