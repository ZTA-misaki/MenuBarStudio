import Foundation

/// Compile-time + pure routing checks for SystemCompatibility.
/// Usage: see docs/TESTING.md (compiled together with Sources/Models/SystemCompatibility.swift).
@main
struct CompatibilityCheck {
    static var failures = 0
    static var checks = 0

    static func expect(_ condition: Bool, _ message: String) {
        checks += 1
        if !condition {
            failures += 1
            print("FAIL: \(message)")
        }
    }

    static func main() {
        // Permission flow routing: exactly the three documented OS eras.
        let cases: [(Int, Int, PermissionFlow, Bool, Bool)] = [
            (14, 0, .accessibility, true, false),
            (15, 7, .accessibility, true, false),
            (26, 6, .accessibility, true, false),
            (27, 0, .deviceControlDataAccess, true, true),
            (27, 2, .deviceControlDataAccess, true, true),
            (27, 3, .overrideProtection, false, true),
            (27, 3, .overrideProtection, false, true),
            (27, 4, .overrideProtection, false, true),
            (28, 0, .overrideProtection, false, true),
        ]
        for (major, minor, flow, prompt, hiding) in cases {
            let profile = SystemCompatibility(major: major, minor: minor)
            expect(profile.permissionFlow == flow, "\(major).\(minor): flow \(profile.permissionFlow) != \(flow)")
            expect(profile.permissionFlow.usesSystemPrompt == prompt, "\(major).\(minor): prompt flag")
            expect(profile.supportsHiding == hiding, "\(major).\(minor): hiding support")
            expect(profile.isSupported == (major >= 14), "\(major).\(minor): supported flag")
        }
        // Divider fallback eligibility: macOS 14–26 yes, 27.x no, future 28+ yes
        // (only consulted when the native visibility framework is unavailable).
        for major in [14, 15, 26] {
            expect(SystemCompatibility(major: major, minor: 0).allowsLegacyDividerFallback, "\(major): legacy fallback eligible")
        }
        for minor in [0, 2, 3, 4] {
            expect(!SystemCompatibility(major: 27, minor: minor).allowsLegacyDividerFallback, "27.\(minor): legacy fallback not eligible")
        }
        expect(SystemCompatibility(major: 28, minor: 0).allowsLegacyDividerFallback, "28.0: future fallback eligible")

        // Build numbers / OS strings.
        expect(SystemCompatibility(major: 27, minor: 3, patch: 1).versionString == "27.3.1", "versionString with patch")
        expect(SystemCompatibility(major: 26, minor: 6).versionString == "26.6", "versionString without patch")
        expect(SystemCompatibility(major: 27, minor: 3).isCompatibilityMode == false, "27.3 is full feature set")
        expect(SystemCompatibility(major: 26, minor: 6).isCompatibilityMode == true, "26.6 is compatibility mode")

        // Parsing guard for the QA override.
        expect(SystemCompatibility.parse("26.6") == SystemCompatibility(major: 26, minor: 6), "parse 26.6")
        expect(SystemCompatibility.parse("27.3.1") == SystemCompatibility(major: 27, minor: 3, patch: 1), "parse 27.3.1")
        expect(SystemCompatibility.parse("27") == SystemCompatibility(major: 27, minor: 0), "parse 27")
        expect(SystemCompatibility.parse("27.x") == nil, "reject non-numeric")
        expect(SystemCompatibility.parse("") == nil, "reject empty")
        expect(SystemCompatibility.parse("1.2.3.4") == nil, "reject too many parts")

        // QA override precedence: environment, then --os-override, then real OS.
        let real = OperatingSystemVersion(majorVersion: 27, minorVersion: 3, patchVersion: 1)
        let env = SystemCompatibility.detect(arguments: ["app", "--os-override", "27.2"], environment: ["MENUBAR_STUDIO_OS_OVERRIDE": "26.6"], os: real)
        expect(env == SystemCompatibility(major: 26, minor: 6), "env override wins")
        let arg = SystemCompatibility.detect(arguments: ["app", "--os-override", "27.2"], environment: [:], os: real)
        expect(arg.permissionFlow == .deviceControlDataAccess, "argument override 27.2")
        let equals = SystemCompatibility.detect(arguments: ["app", "--os-override=27.2"], environment: [:], os: real)
        expect(equals.permissionFlow == .deviceControlDataAccess, "argument override --os-override=27.2")
        let invalid = SystemCompatibility.detect(arguments: ["app"], environment: ["MENUBAR_STUDIO_OS_OVERRIDE": "bad"], os: real)
        expect(invalid == SystemCompatibility(major: 27, minor: 3, patch: 1), "invalid override falls back to real OS")
        let normal = SystemCompatibility.detect(arguments: ["app"], environment: [:], os: real)
        expect(normal.permissionFlow == .overrideProtection, "real 27.3 → override flow")

        if failures > 0 {
            print("\(failures) of \(checks) compatibility checks FAILED")
            exit(1)
        }
        print("All \(checks) compatibility checks passed.")
    }
}
