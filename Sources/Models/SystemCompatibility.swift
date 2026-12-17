import Foundation

/// How macOS expects an app that reads other apps' menu bar items through
/// Accessibility to ask for the permission.
///
/// The permission has been renamed twice:
/// * macOS 14–26: Privacy & Security → Accessibility. The system prompt
///   (`AXIsProcessTrustedWithOptions` with `prompt: true`) still works.
/// * macOS 27.0–27.2: renamed to "Device Control and Data Access"; the prompt
///   still works and the app appears under that pane.
/// * macOS 27.3+: renamed to "System & App Protection Override". The prompt is
///   suppressed and does not add the app to the list; the user must add the app
///   manually and choose "Override System Protections".
enum PermissionFlow: String, Equatable {
    case accessibility
    case deviceControlDataAccess
    case overrideProtection

    /// Whether the old `AXIsProcessTrustedWithOptions(prompt: true)` call is
    /// useful on this system. It must NOT be called on macOS 27.3+, where it is
    /// suppressed but can block the caller for ~8–10 seconds and open the
    /// General pane.
    var usesSystemPrompt: Bool { self != .overrideProtection }
}

/// Which hiding implementation was selected for this launch.
enum HidingBackend: String, Equatable {
    /// macOS 27+ MenuBarClientCore visibility restriction (per-item, runtime probed).
    case nativeVisibility
    /// Experimental expanded-separator section hide (macOS 14–26, or a future
    /// system where the native framework is missing).
    case dividerFallback
    /// No usable mechanism on this OS.
    case unavailable
}

/// Pure, testable description of the running macOS version and what this
/// build can do on it. Values are read once at launch; the app never changes
/// behaviour mid-session.
struct SystemCompatibility: Equatable {
    let major: Int
    let minor: Int
    let patch: Int

    /// Oldest deployment target this build supports (Apple Silicon).
    static let minimumMajor = 14

    init(major: Int, minor: Int, patch: Int = 0) {
        self.major = major
        self.minor = minor
        self.patch = patch
    }

    var versionString: String {
        patch > 0 ? "\(major).\(minor).\(patch)" : "\(major).\(minor)"
    }

    /// Oldest supported runtime. Info.plist enforces the same floor; this
    /// value is used by the About compatibility banner and routing checks.
    var isSupported: Bool { major >= Self.minimumMajor }

    /// Permission flow selected from the running OS version.
    var permissionFlow: PermissionFlow {
        if major > 27 { return .overrideProtection }
        if major == 27 {
            return minor >= 3 ? .overrideProtection : .deviceControlDataAccess
        }
        return .accessibility
    }

    /// Hiding uses the MenuBarClientCore visibility restriction introduced in
    /// macOS 27. The actual framework is probed at runtime by VisibilityService.
    var supportsHiding: Bool { major >= 27 }

    /// True when the app runs on an older system with hiding unavailable.
    var isCompatibilityMode: Bool { !supportsHiding }

    /// Whether the expanded-divider fallback is worth offering when the native
    /// visibility framework is unavailable.
    ///
    /// It is proven on macOS 14–26. macOS 27 removed the expanded-length
    /// behaviour, so it is never offered there. On a future major version
    /// (28+) we try it as an experimental fallback if the native framework is
    /// missing, so an OS update does not leave the user with no hiding path at
    /// all; the app re-probes on every launch and needs no reinstall.
    var allowsLegacyDividerFallback: Bool { major != 27 }

    // MARK: Detection

    /// Detect the running OS. The optional environment/argument override is
    /// for compatibility QA only (`--os-override 26.6`,
    /// `MENUBAR_STUDIO_OS_OVERRIDE=27.2`, or the temporary QA default
    /// `qaOSOverride`); it only selects guidance / capability routing and never
    /// changes hiding semantics or the real OS check. Normal launches use the
    /// real `ProcessInfo` version.
    static func detect(
        arguments: [String] = CommandLine.arguments,
        environment: [String: String] = ProcessInfo.processInfo.environment,
        os: OperatingSystemVersion = ProcessInfo.processInfo.operatingSystemVersion
    ) -> SystemCompatibility {
        if let raw = environment["MENUBAR_STUDIO_OS_OVERRIDE"],
           let parsed = parse(raw) {
            return parsed
        }
        if let raw = overrideArgument(in: arguments), let parsed = parse(raw) {
            return parsed
        }
        if let raw = UserDefaults.standard.string(forKey: "qaOSOverride"), let parsed = parse(raw) {
            return parsed
        }
        return SystemCompatibility(major: os.majorVersion, minor: os.minorVersion, patch: os.patchVersion)
    }

    static func current() -> SystemCompatibility { detect() }

    private static func overrideArgument(in arguments: [String]) -> String? {
        var index = 0
        while index < arguments.count {
            let argument = arguments[index]
            if argument == "--os-override", index + 1 < arguments.count {
                return arguments[index + 1]
            }
            if argument.hasPrefix("--os-override=") {
                return String(argument.dropFirst("--os-override=".count))
            }
            index += 1
        }
        return nil
    }

    /// Parses "26", "26.6" or "27.3.1". Returns nil for anything else so a
    /// malformed QA override falls back to the real OS version.
    static func parse(_ raw: String) -> SystemCompatibility? {
        let parts = raw.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: ".", omittingEmptySubsequences: false)
        guard (1...3).contains(parts.count) else { return nil }
        var numbers: [Int] = []
        for part in parts {
            guard !part.isEmpty, part.count <= 2, part.allSatisfy({ $0.isNumber }), let value = Int(part) else { return nil }
            numbers.append(value)
        }
        while numbers.count < 3 { numbers.append(0) }
        return SystemCompatibility(major: numbers[0], minor: numbers[1], patch: numbers[2])
    }
}
