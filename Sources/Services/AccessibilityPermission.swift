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
/// "Override System Protections". We therefore register an AX request (so the
/// app appears under "Recently Requested" where available) and open that pane
/// directly instead of relying on the old prompt.
enum AccessibilityPermission {
    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!

    /// Registers an Accessibility request with TCC and opens the permission
    /// pane. On macOS 27.3 the prompt is suppressed (a documented system
    /// change), so opening the pane is what actually lets the user grant it;
    /// the request call still helps the app show up under “Recently
    /// Requested” in the pane's + menu. On earlier systems the prompt may also
    /// appear.
    static func beginGrantFlow() {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        let options = [key: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
        openSettings()
    }

    static func openSettings() {
        NSWorkspace.shared.open(settingsURL)
    }
}
