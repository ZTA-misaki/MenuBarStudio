# Security Policy

MenuBar Studio is a local-only macOS utility. It reads menu bar structure through Accessibility (read-only), writes two host spacing preferences, and — on macOS 27 only — uses an undocumented private framework to hide menu bar items. On macOS 14–26 the optional experimental hide is an ordinary expanded `NSStatusItem` separator (no private APIs, no Accessibility grant). It has no network code.

## Supported versions

| Version | Supported |
| --- | --- |
| 1.3.x (current: 1.3.1) | Yes |
| 1.2.x and earlier | No |

Only the latest 1.4.x release receives fixes; fixes ship in the next release (no backports). macOS 14+ on Apple Silicon only; native per-item hiding requires macOS 27.

## Reporting a vulnerability

**Do not open a public issue for a security vulnerability.** Use **GitHub Security Advisories**: repository **Security** tab → **Report a vulnerability** (private to you and the maintainers). There is no security email address.

Include: impact (what an attacker could do), affected version/build + macOS build + chip, reproduction or PoC, Accessibility state, and any suggested fix. We respond on a best-effort basis; there is no bounty or fixed deadline. Please allow a reasonable time to fix before publishing; we prefer coordinated disclosure and can credit you.

## Security-relevant properties

- **No network, no telemetry.** No networking code, analytics, crash reporting, auto-update or network entitlement.
- **Accessibility is the only permission.** Read-only `AXExtrasMenuBar` and `AXRole` checks; no Screen Recording, Input Monitoring, Full Disk Access or Automation. No window contents, keystrokes, screen contents or clipboard are read.
- **Permission flow.** The app cannot grant itself Accessibility and never asks for the Mac password. It opens the System Settings permission anchor (`Privacy_Accessibility`) and the user performs the add/override and password steps in macOS's own dialogs. On macOS 14–27.2 the app also calls `AXIsProcessTrustedWithOptions(prompt: true)` so the system can show its prompt and register the app; on macOS 27.3+ it does not call the prompt (suppressed and blocking there). No request is registered on 27.3+.
- **Local data.** `UserDefaults` (`com.zta.MenuBarStudio`): hidden sets, spacing exclusions, pinned apps, `autoApply`, initial spacing, known menu bar bundles/counts, `appLanguage`. Host preference: `NSStatusItemSpacing`. AppKit saves the window frame. The obsolete `NSStatusItemSelectionPadding` value and `initialPadding` default written by 1.4.0 and earlier are deleted at launch; they are no longer written. No menu bar titles, inventory snapshots or accessibility-tree content are persisted. Translation tables are bundled JSON; no remote content.
- **Hiding.** Uses `MenuBarClientCore.framework` (`MBAssessmentModeConfiguration` / `MBAssessmentModeAssertion`) via runtime lookup; the assertion is held only by the running process and released on quit, crash or **全部显示**. Hiding is an allow-list; blockers pause it rather than over-hide.
- **Signing.** Builds are ad-hoc signed and not notarized; not App Store eligible. Releases are built from this source; no auto-update. Replacing or rebuilding can require granting Accessibility again.

## Safer use

- Download the DMG (or zip) only from this repository's Releases page, or build from source. Do not disable Gatekeeper globally.
- Keep the app in `/Applications`; it pauses hiding if it runs elsewhere and blocks hiding when visible apps outside `/Applications` would be hidden unintentionally.
- Review the permission guide in the app or [TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md) before granting; remove the Accessibility entry with **−** to revoke. **全部显示** or quitting releases hiding.
- Uninstall: quit, remove `/Applications/MenuBar Studio.app`, `defaults delete com.zta.MenuBarStudio`, delete the two host spacing keys, and remove the Accessibility entry. Commands: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#install-reset-and-uninstall).
- Never include credentials, tokens, signing identities or notarization profiles in issues, PRs or commits.

## Scope

In scope: vulnerabilities in the app's code, build scripts or bundled resources; reports demonstrating use of Accessibility beyond the documented read-only menu bar subset; unexpected persistence, network access, privilege use or hiding of items the user did not select. Out of scope: vulnerabilities in macOS, `MenuBarClientCore`, Accessibility or third-party apps (report to Apple or the vendor); the documented private-API and ad-hoc-signing limitations; expected behaviour (app restarts for spacing, per-app hiding, affected Notification Center/indicators, blockers, restore on quit); reports requiring root/admin or an already-compromised machine; missing hardening (hardened runtime, notarization, sandbox, auto-update) as pure feature requests.
