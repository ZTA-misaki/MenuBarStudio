import Foundation

/// The five interface languages supported by MenuBar Studio.
/// Native names are intentionally never translated; they are what users look
/// for in a language picker, regardless of the current interface language.
enum AppLanguage: String, CaseIterable, Identifiable {
    case zhHans = "zh-Hans"
    case en = "en"
    case ja = "ja"
    case ko = "ko"
    case ru = "ru"

    var id: String { rawValue }

    var nativeName: String {
        switch self {
        case .zhHans: return "简体中文"
        case .en: return "English"
        case .ja: return "日本語"
        case .ko: return "한국어"
        case .ru: return "Русский"
        }
    }

    var englishName: String {
        switch self {
        case .zhHans: return "Chinese (Simplified)"
        case .en: return "English"
        case .ja: return "Japanese"
        case .ko: return "Korean"
        case .ru: return "Russian"
        }
    }

    /// A short glyph for the language card.
    var tileLabel: String {
        switch self {
        case .zhHans: return "中"
        case .en: return "EN"
        case .ja: return "あ"
        case .ko: return "한"
        case .ru: return "РУ"
        }
    }

    var localeIdentifier: String {
        switch self {
        case .zhHans: return "zh_CN"
        case .en: return "en_US"
        case .ja: return "ja_JP"
        case .ko: return "ko_KR"
        case .ru: return "ru_RU"
        }
    }

    var listSeparator: String {
        switch self {
        case .zhHans, .ja: return "、"
        default: return ", "
        }
    }

    /// First supported language from the user's macOS preferred languages;
    /// falls back to Simplified Chinese (the original interface language).
    static func defaultLanguage() -> AppLanguage {
        for identifier in Locale.preferredLanguages {
            let lower = identifier.lowercased()
            if lower.hasPrefix("zh") { return .zhHans }
            if lower.hasPrefix("en") { return .en }
            if lower.hasPrefix("ja") { return .ja }
            if lower.hasPrefix("ko") { return .ko }
            if lower.hasPrefix("ru") { return .ru }
        }
        return .zhHans
    }
}

extension Notification.Name {
    static let appLanguageDidChange = Notification.Name("com.zta.MenuBarStudio.languageDidChange")
}

/// Lightweight runtime localization: JSON tables live in
/// `Resources/Localization/<language>.json` (copied into the app bundle by
/// `Scripts/build.sh`) and are keyed by the original Simplified Chinese UI
/// string. Missing keys fall back to Chinese, then to the key itself, so a
/// partially translated build never shows blank UI.
///
/// SwiftUI views use `"中文".localized` (through the `String` extension) or
/// `model.t(...)` / `model.tf(...)` for dynamic strings. Switching language
/// updates `L10n.current`, the `AppModel.language` published property, and
/// forces the page subtree to be rebuilt (`.id(model.language)` in RootView),
/// so every visible string changes immediately without restarting the app.
enum L10n {
    /// The current interface language. Kept in sync by `AppModel`
    /// (`start()` / `setLanguage(_:)`) on the main thread.
    static var current: AppLanguage = .zhHans

    private static var tables: [AppLanguage: [String: String]] = [:]
    private static var loaded = false

    private static func loadIfNeeded() {
        guard !loaded else { return }
        loaded = true
        for language in AppLanguage.allCases {
            guard let url = Bundle.main.url(
                forResource: language.rawValue,
                withExtension: "json",
                subdirectory: "Localization"
            ) else { continue }
            guard let data = try? Data(contentsOf: url),
                  let dict = try? JSONSerialization.jsonObject(with: data) as? [String: String] else { continue }
            tables[language] = dict
        }
    }

    static func t(_ key: String, language: AppLanguage? = nil) -> String {
        loadIfNeeded()
        let language = language ?? current
        if let value = tables[language]?[key], !value.isEmpty { return value }
        if let value = tables[.zhHans]?[key], !value.isEmpty { return value }
        return key
    }

    static func has(_ key: String, language: AppLanguage? = nil) -> Bool {
        loadIfNeeded()
        let language = language ?? current
        return tables[language]?[key] != nil || tables[.zhHans]?[key] != nil
    }

    /// Formats a localized format key. Args correspond to positional
    /// specifiers (`%1$d`, `%2$@`, …) so translations may reorder them.
    static func f(_ key: String, language: AppLanguage? = nil, _ args: CVarArg...) -> String {
        let language = language ?? current
        let format = t(key, language: language)
        guard !args.isEmpty else { return format }
        return String(format: format, locale: Locale(identifier: language.localeIdentifier), arguments: args)
    }
}

extension String {
    /// Localizes this string as a key in the current interface language.
    /// Unknown strings are returned unchanged.
    var localized: String { L10n.t(self) }
}
