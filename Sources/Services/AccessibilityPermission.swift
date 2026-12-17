import AppKit
import ApplicationServices

/// Accessibility (AX) is the only public way for one process to ask another
/// which status items it publishes (`AXExtrasMenuBar`). Every serious macOS
/// menu bar manager (Ice, Thaw, Bartender…) relies on it for the same reason.
/// The permission is used read-only: we only inspect each app's own extras
/// menu bar, never its windows or keystrokes.
///
/// The permission and its pane changed names twice, so the click path is
/// selected from `PermissionFlow` (see SystemCompatibility):
///
/// * macOS 14–26: Privacy & Security → Accessibility. The system prompt is
///   still available and lists the app automatically.
/// * macOS 27.0–27.2: renamed to "Device Control and Data Access"; the prompt
///   is still available.
/// * macOS 27.3+: "System & App Protection Override". The system no longer
///   shows the old alert and does not add the app to the list automatically.
///   The user adds the app under that pane and chooses "Override System
///   Protections". We open the pane directly.
///
/// Do NOT call `AXIsProcessTrustedWithOptions(prompt: true)` on macOS 27.3+:
/// it no longer shows a prompt but can block the caller for ~8–10 seconds and
/// open System Settings at the wrong (General) pane. On macOS 14–27.2 it is
/// the supported way to show the system prompt and register the app in the
/// permission list, so `beginGrantFlow(for:)` calls it and then opens the
/// matching pane. The same System Settings URL is used on every system: the
/// TCC anchor resolves to the current pane name (Accessibility, Device Control
/// and Data Access, or System & App Protection Override).
enum AccessibilityPermission {
    static var isTrusted: Bool {
        AXIsProcessTrusted()
    }

    static let settingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!

    /// Starts the flow appropriate for the running macOS version. On macOS
    /// 14–27.2 this first shows the system permission prompt (which registers
    /// the app in the pane); on 27.3+ it only opens the pane directly.
    /// Synchronous and cheap so the button reacts immediately on every page.
    static func beginGrantFlow(for flow: PermissionFlow) {
        if flow.usesSystemPrompt {
            let promptKey = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
            _ = AXIsProcessTrustedWithOptions([promptKey: true] as CFDictionary)
        }
        openSettings()
    }

    static func openSettings() {
        NSWorkspace.shared.open(settingsURL)
    }
}
