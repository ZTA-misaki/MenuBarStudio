# Security Policy

_Last reviewed: 2026-12-20 · applies to MenuBar Studio 1.4.1._

MenuBar Studio is a local-only macOS utility for macOS 14+ on Apple Silicon. It reads menu bar structure read-only (`AXExtrasMenuBar`), writes a single host spacing preference (`NSStatusItemSpacing`), and — on macOS 27 only — uses an undocumented private framework to hide menu bar items. On macOS 14–26 the optional experimental hide is an ordinary expanded `NSStatusItem` separator (no private APIs, no Accessibility grant). It has no network code.

## Supported versions

| Version | Supported |
| --- | --- |
| 1.4.x (current: 1.4.1) | **Yes** |
| 1.3.x and earlier | No |

Only the latest 1.4.x release receives fixes; fixes ship in the next release (no backports). macOS 14+ on Apple Silicon only; native per-item hiding requires macOS 27. See [docs/TESTING.md](docs/TESTING.md) for the exact verification scope (live testing was performed on macOS 27.3 in fallback mode).

## Reporting a vulnerability

**Do not open a public issue for a security vulnerability.** Use **GitHub Security Advisories**: repository **Security** tab → **Report a vulnerability** (private to you and the maintainers). There is no security email address.

Include: impact (what an attacker could do), affected version/build + macOS build + chip, reproduction or PoC, permission state, and any suggested fix. We respond on a best-effort basis; there is no bounty or fixed deadline. Please allow a reasonable time to fix before publishing; we prefer coordinated disclosure and can credit you.

## Security-relevant properties

- **No network, no telemetry.** No networking code, analytics, crash reporting, auto-update or network entitlement.
- **Permission model follows macOS.** MenuBar Studio never grants itself anything and never asks for the Mac password; all permission and password steps happen in macOS's own System Settings / system dialogs.
  | Your macOS | Permission pane the app opens | What it is used for |
  | --- | --- | --- |
  | **14–26** | Privacy & Security → **Accessibility** | Read-only `AXExtrasMenuBar` discovery. The system prompt is used. |
  | **27.0–27.2** | Privacy & Security → **Device Control and Data Access** | The same read-only discovery under the newer pane. The system prompt is used. |
  | **27.3+** | Privacy & Security → **System & App Protection Override** | The same read-only discovery; the user manually adds the app and confirms the override. The old prompt is suppressed on 27.3+ and is not called. |
  No Screen Recording, Input Monitoring, Full Disk Access or Automation is requested. No window contents, keystrokes, screen contents or clipboard are read.
- **Read-only discovery.** Accessibility is used for `AXExtrasMenuBar` / `AXRole` checks only. Menu bar titles, inventory snapshots and accessibility-tree content are not persisted.
- **Hiding.** On macOS 27 the app uses `MenuBarClientCore.framework` (`MBAssessmentModeConfiguration` / `MBAssessmentModeAssertion`) via runtime lookup; the assertion is held only by the running process and released on quit, crash or **Show All / 全部显示**. Hiding is an allow-list; safety blockers pause it rather than over-hide. On macOS 14–26 the experimental separator hide is an ordinary expanded `NSStatusItem` and needs no Accessibility grant.
- **Local data.**
  - `UserDefaults` (`com.zta.MenuBarStudio`): hidden sets, spacing exclusions, pinned apps, `autoApply`, initial spacing, known menu bar bundles/counts, `appLanguage`.
  - Host preference: `NSStatusItemSpacing` only.
  - AppKit saves the window frame. The obsolete `NSStatusItemSelectionPadding` value and the `initialPadding` default written by 1.4.0 and earlier are deleted at launch and are no longer written.
  - Translation tables are bundled JSON; there is no remote content.
- **Permission flow.** The app opens the permission pane for the running macOS version and the user performs the add/override and password steps in macOS's own dialogs. On macOS 14–27.2 the app also calls `AXIsProcessTrustedWithOptions(prompt: true)` so the system can show its prompt and register the app; on macOS 27.3+ it does not call that prompt. No permission request is registered on 27.3+.
- **Signing.** Builds are ad-hoc signed and not notarized; not App Store eligible. Releases are built from this source; no auto-update. Replacing or rebuilding can require granting permission again.

## Safer use

- Download the DMG (or zip) only from this repository's Releases page, or build from source. Do not disable Gatekeeper globally. Verify `SHA256SUMS.txt` when in doubt.
- Keep the app in `/Applications`; it pauses hiding if it runs elsewhere and blocks hiding when visible apps outside `/Applications` would be hidden unintentionally.
- Review the permission guide in the app or [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) before granting. **全部显示** or quitting releases hiding.
- **Revoke permission** in the pane that matches your macOS: switch off/remove MenuBar Studio under **Accessibility** (14–26) or **Device Control and Data Access** (27.0–27.2), or remove its **System & App Protection Override** entry (27.3+). If you also want to remove the host preference, run `defaults -currentHost delete -globalDomain NSStatusItemSpacing` (this resets spacing for all apps).
- **Uninstall:** quit, remove `/Applications/MenuBar Studio.app`, run `defaults delete com.zta.MenuBarStudio`, optionally remove the host spacing key above, and revoke the permission entry. Commands and reset details: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#install-reset-and-uninstall).
- Never include credentials, tokens, signing identities or notarization profiles in issues, PRs or commits.

## Scope

In scope: vulnerabilities in the app's code, build scripts or bundled resources; reports demonstrating use of Accessibility beyond the documented read-only menu bar subset; unexpected persistence, network access, privilege use or hiding of items the user did not select. Out of scope: vulnerabilities in macOS, `MenuBarClientCore`, Accessibility or third-party apps (report to Apple or the vendor); the documented private-API and ad-hoc-signing limitations; expected behaviour (app restarts for spacing, per-app hiding, affected Notification Center/indicators, blockers, restore on quit); reports requiring root/admin or an already-compromised machine; missing hardening (hardened runtime, notarization, sandbox, auto-update) as pure feature requests.
