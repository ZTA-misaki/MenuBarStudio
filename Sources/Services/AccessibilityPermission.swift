import AppKit
import ApplicationServices

/// Accessibility (AX) is the only public way for one process to ask another
/// which status items it publishes (`AXExtrasMenuBar`). Every serious macOS
/// menu bar manager (Ice, Thaw, Bartender…) relies on it for the same reason.
/// The permission is used read-only: we only inspect each app's own extras
/// menu bar, never its windows or keystrokes.
///
/// macOS 27.3 changed how this permission is granted: the system no longer
/// shows the "Open System Settings / Deny" alert and does not add the app to
/// the list automatically. Instead the user adds the app under
/// System Settings → Privacy & Security → System & App Protection Override
/// (`系统与 App 保护覆盖` in the Simplified Chinese UI) and chooses
/// "Override System Protections". We therefore open that pane directly.
///
/// Do NOT call `AXIsProcessTrustedWithOptions(prompt: true)` in the click
/// path here: on macOS 27.3 it no longer shows a prompt but can block the
/// caller for ~8–10 seconds and opens System Settings at the wrong (General)
/// pane, which made the click look dead and raced the direct open below.
/// The user can pick the app via "+" → "Choose App…" in the permission pane.
enum AccessibilityPermission {
    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!

    /// Opens the permission pane directly. Kept synchronous and cheap so the
    /// button reacts immediately on every page.
    static func beginGrantFlow() {
        openSettings()
    }

    static func openSettings() {
        NSWorkspace.shared.open(settingsURL)
    }
}
