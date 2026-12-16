import AppKit
import ApplicationServices

/// Accessibility (AX) is the only public way for one process to ask another
/// which status items it publishes (`AXExtrasMenuBar`). Every serious macOS
/// menu bar manager (Ice, Thaw, Bartender…) relies on it for the same reason.
/// The permission is used read-only: we only inspect each app's own extras
/// menu bar, never its windows or keystrokes.
enum AccessibilityPermission {
    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    /// Shows the system prompt that offers to open System Settings › Privacy &
    /// Security › Accessibility. The user still has to flip the switch.
    static func requestPrompt() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [key: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
