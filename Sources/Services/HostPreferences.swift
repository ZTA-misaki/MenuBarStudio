import Foundation

/// Reads and writes the per-host global preference that AppKit's
/// NSSystemStatusBar honours for icon spacing: `NSStatusItemSpacing`.
enum HostPreferences {
    static let spacingKey = "NSStatusItemSpacing"

    /// Removed in the post-1.4.0 cleanup: 1.4.0 and earlier exposed an
    /// ineffective “Selection Padding” slider that wrote this key. It is no
    /// longer written; the leftover value is removed once at launch so macOS's
    /// own default applies again.
    static let legacyPaddingKey = "NSStatusItemSelectionPadding"

    /// The value macOS uses when the preference has never been written.
    static let systemDefaultSpacing = 16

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
