import AppKit

/// Experimental hiding for macOS 14–26, where the macOS 27 menu bar
/// visibility restriction does not exist.
///
/// Uses the long-standing expanded `NSStatusItem` divider technique (the same
/// approach as Dozer and Hidden Bar): our own separator status item is
/// expanded to a bounded width, which pushes every status item to its LEFT
/// off-screen. It is a section hide, not per-item hiding; it uses no private
/// APIs and needs no Accessibility permission, and it lasts only while MenuBar
/// Studio is running (quitting removes the separator and restores everything).
///
/// The width is bounded because very large lengths (for example 10,000 pt)
/// caused multi-GB memory growth in macOS 26's menu bar layout (Hidden Bar
/// #344). On macOS 27 the expanded-length technique no longer hides items, so
/// this service is only driven when `SystemCompatibility.supportsHiding` is
/// false (macOS 14–26).
@MainActor
final class LegacyDividerHider {
    /// Width of the visible separator while it is NOT hiding anything; also
    /// the length the user can Command-drag to choose the boundary.
    static let visibleLength: CGFloat = NSStatusItem.squareLength
    static let minimumExpandedLength: CGFloat = 500
    static let preferredMargin: CGFloat = 200
    static let maximumExpandedLength: CGFloat = 4000
    static let autosaveName = "com.zta.MenuBarStudio.legacyHideDivider"

    private var item: NSStatusItem?
    private(set) var isActive = false

    /// Bounded expanded length for a given screen width.
    static func expandedLength(screenWidth: CGFloat) -> CGFloat {
        max(minimumExpandedLength, min(screenWidth + preferredMargin, maximumExpandedLength))
    }

    private static func widestScreenWidth() -> CGFloat {
        let widths = NSScreen.screens.map { $0.frame.width }
        return widths.max() ?? 1440
    }

    /// Creates the separator if needed. `active == false` collapses it back
    /// to a small, draggable ↕/↔ icon; the separator stays until the app quits
    /// or `removeDivider()` is called, so the user can reposition it.
    func setActive(_ active: Bool) {
        ensureDivider()
        isActive = active
        item?.length = active ? Self.expandedLength(screenWidth: Self.widestScreenWidth()) : Self.visibleLength
        updateTooltip()
    }

    /// Removes the separator from the menu bar. All icons are visible again.
    func removeDivider() {
        if let item = item {
            NSStatusBar.system.removeStatusItem(item)
        }
        item = nil
        isActive = false
    }

    private func ensureDivider() {
        guard item == nil else { return }
        let newItem = NSStatusBar.system.statusItem(withLength: Self.visibleLength)
        newItem.autosaveName = Self.autosaveName
        if let button = newItem.button {
            let config = NSImage.SymbolConfiguration(pointSize: 11, weight: .semibold)
            let image = NSImage(
                systemSymbolName: "arrow.left.and.right",
                accessibilityDescription: "隐藏分隔条".localized
            )?.withSymbolConfiguration(config)
            image?.isTemplate = true
            button.image = image
            button.toolTip = "隐藏分隔条：⌘ 拖动调整位置".localized
            button.setAccessibilityLabel("隐藏分隔条".localized)
        }
        item = newItem
        updateTooltip()
    }

    private func updateTooltip() {
        item?.button?.toolTip = (
            isActive
                ? "隐藏分隔条（生效中，关闭开关或退出应用可恢复）"
                : "隐藏分隔条：⌘ 拖动调整位置"
        ).localized
    }
}
