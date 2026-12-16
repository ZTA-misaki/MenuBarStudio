import Foundation

/// Reads and writes the per-host global preferences that AppKit's
/// NSSystemStatusBar honours: `NSStatusItemSpacing` and
/// `NSStatusItemSelectionPadding`.
enum HostPreferences {
    static let spacingKey = "NSStatusItemSpacing"
    static let paddingKey = "NSStatusItemSelectionPadding"

    /// The value macOS uses when the preference has never been written.
    static let systemDefaultSpacing = 16
    static let systemDefaultPadding = 16

    static func integer(forKey key: String) -> Int? {
        if let value = CFPreferencesCopyValue(
            key as CFString,
            kCFPreferencesAnyApplication,
            kCFPreferencesCurrentUser,
            kCFPreferencesCurrentHost
        ) as? NSNumber {
            return value.intValue
        }
        return nil
    }

    static func setInteger(_ value: Int, forKey key: String) {
        CFPreferencesSetValue(
            key as CFString,
            NSNumber(value: value),
            kCFPreferencesAnyApplication,
            kCFPreferencesCurrentUser,
            kCFPreferencesCurrentHost
        )
        CFPreferencesSynchronize(
            kCFPreferencesAnyApplication,
            kCFPreferencesCurrentUser,
            kCFPreferencesCurrentHost
        )
    }

    static func remove(key: String) {
        CFPreferencesSetValue(
            key as CFString,
            nil,
            kCFPreferencesAnyApplication,
            kCFPreferencesCurrentUser,
            kCFPreferencesCurrentHost
        )
        CFPreferencesSynchronize(
            kCFPreferencesAnyApplication,
            kCFPreferencesCurrentUser,
            kCFPreferencesCurrentHost
        )
    }
}
