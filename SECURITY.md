# Security Policy

MenuBar Studio is a local-only macOS utility that reads menu bar structure through Accessibility, changes two host preferences and uses an undocumented private framework to hide menu bar items. This page explains how to report a security issue, what is in scope, and the security-relevant properties and limitations of the app.

## Supported versions

| Version | Supported |
| --- | --- |
| 1.2.x (current: 1.2.2) | Yes |
| 1.1.x and earlier | No |

Only the latest 1.2.x release receives fixes. Fixes are shipped in the next release; there are no backports to older versions. The app supports macOS 27 on Apple Silicon only.

## Reporting a vulnerability

**Please do not open a public GitHub issue for a security vulnerability.** Public disclosure before a fix puts users at risk.

Use **GitHub Security Advisories**: on the repository's **Security** tab, choose **Report a vulnerability**. This creates a private advisory visible only to you and the maintainers. There is no security email address; please do not send reports to third parties or post details publicly.

A useful report includes:

- A description of the issue and its security impact (what an attacker could do, and what they would need).
- The affected app version and build (`CFBundleShortVersionString` / `CFBundleVersion`), macOS version and build, and chip.
- Step-by-step reproduction, or a proof of concept; relevant logs or screenshots (redact personal data).
- Whether Accessibility was granted and whether the app was running from `/Applications`.
- Any suggested fix or mitigation you have in mind.

We will acknowledge reports on a best-effort basis and may ask for more information. There is no bug bounty and no fixed response deadline; this is a small volunteer project. We ask that you give us a reasonable opportunity to investigate and release a fix before publishing details. If you cannot use GitHub's private reporting, open a public issue that contains **no vulnerability details** and asks a maintainer to open a private channel.

Please act in good faith and only test against your own Mac and data, or with explicit permission. Do not access other people's data or degrade their systems.

## What the app does (security-relevant properties)

- **No network, no telemetry.** There is no networking code, no analytics, no crash reporting, no auto-update and no network entitlement. It cannot send the inventory or settings anywhere.
- **Accessibility is the only permission requested.** It is used read-only, to read each running app's `AXExtrasMenuBar` for item counts and to check whether an app exposes an `AXRole` attribute. The app does not read window contents, keystrokes, screen contents or the clipboard. It does not request Screen Recording, Input Monitoring, Full Disk Access or Automation.
- **Permission flow.** The app cannot grant itself Accessibility and never asks for the Mac password. On macOS 27.3 the user adds it under System Settings → Privacy & Security → **系统与 App 保护覆盖** (System & App Protection Override) with **+** and chooses **覆盖系统保护 / Override System Protections**; the app only opens that pane and reads the trust state with `AXIsProcessTrusted()`. Since 1.2.0 the primary button no longer calls `AXIsProcessTrustedWithOptions` (the prompt API is suppressed on 27.3, can block for ~8–10 s and does not add the app to the list) and does not register a request. The override confirmations and the Mac password are entered into macOS's own dialogs. 1.2.1 changes only hit testing and first-click handling on the permission card; it does not change TCC handling or data flows. 1.2.2 changes only non-Chinese translation tables, the localisation checker and documentation; no code, TCC handling or data flows changed.
- **Not sandboxed.** The hiding mechanism and cross-app Accessibility access require an unsandboxed process. There is no entitlements file.
- **No third-party code or dependencies.** The app links system frameworks only. The complete implementation is in `Sources/`.
- **Process execution.** The only helper process it runs is `/usr/bin/open` with arguments to relaunch apps it is restarting (`-g -a <path>`, falling back to `-g -b <bundle-id>`). It sends `SIGTERM` (and then `SIGKILL`) to the processes of participating menu bar apps that it is relaunching. It opens the Accessibility permission pane in System Settings when you press **打开授权设置…**.
- **Private API.** Hiding uses `MenuBarClientCore.framework` (`MBAssessmentModeConfiguration` / `MBAssessmentModeAssertion`) through runtime lookup, plus the undocumented `MBSystemItemIdentifier` numeric IDs. Availability is checked before activation; the framework is loaded from the system path. If it is missing or changed, hiding reports an error rather than crashing.
- **Data stored locally.** App settings and caches are in `UserDefaults` for `com.zta.MenuBarStudio`: hidden sets (system IDs and bundle IDs), spacing exclusions, pinned apps, `autoApply`, initial spacing values, known menu bar bundle IDs and per-app item counts, and the interface language (`appLanguage`). Two host-level preferences (`NSStatusItemSpacing`, `NSStatusItemSelectionPadding`) are written in the per-user, per-host global domain. AppKit saves the window frame. Menu bar item titles and inventory contents are not persisted.
- **Localisation data.** The five interface translation tables are JSON files bundled in `Resources/Localization` and loaded from the app's own bundle; there is no remote content, translation service or network lookup. The UI text and the selected language never leave the Mac. The non-Chinese permission cards use the official macOS 27.3 System Settings names for that language and contain no Chinese labels or notes.
- **State release.** The hiding assertion is held only by the running process. Quitting the app, pressing **全部显示**, or the process exiting releases it and restores hidden icons.
- **Signing and distribution.** Builds are ad-hoc signed and not notarized; the app is not App Store eligible. Releases are built from this source; there is no automatic update channel. Because the signature is ad-hoc, replacing or rebuilding the app changes its code requirement; macOS may treat it as a new app and the Accessibility grant may no longer apply, so the app may need to be added again under System & App Protection Override (macOS 27.3).

## Scope

**In scope — please report**

- Unintended reading, storage, exposure or transmission of data beyond what is described above (for example reading window contents, persisting menu bar item titles, any network activity).
- Bypassing the safety blockers in `AppModel.visibilityBlockers()` so that hiding activates when it should pause, or partially hides icons in a way that contradicts the documented safety behaviour; failures to release the assertion on quit or on `全部显示`.
- Command injection, argument injection or path-handling issues in the relaunch path (`SpacingService` → `/usr/bin/open`), or in any handling of app paths, bundle IDs or item names.
- Local privilege or persistence issues introduced by the app or its build/install scripts (for example writing outside the documented preferences, running commands from untrusted paths, or weak file handling).
- Denial-of-service conditions caused by the app itself (for example an unbounded wait or resource exhaustion triggered by a hostile app's Accessibility response) that are specific to MenuBar Studio's handling.
- Supply-chain or distribution issues: release artefacts not matching the source, tampering, or any update mechanism (the project currently has none).

**Out of scope**

- Vulnerabilities in macOS, `MenuBarClientCore`, Accessibility itself, or third-party apps. Report those to Apple or the relevant vendor.
- The documented use of a private, undocumented API, the resulting risk that a future macOS breaks hiding, or the fact that the app is ad-hoc signed and not notarized. These are known limitations ([README](README.md#compatibility-and-limitations)).
- Expected, documented behaviour: menu bar apps being terminated and relaunched when spacing changes; hiding applies to an entire app's icons; hiding can affect Notification Center clicks and microphone/camera indicators; the app pauses hiding when blockers are present; hidden icons come back when the app quits.
- Issues that require root, administrator privileges, or an already-compromised machine, or that rely on social engineering or physical access.
- "The app can read stuff because Accessibility is powerful." Accessibility is a broad permission by design; MenuBar Studio's code only uses the menu bar subset, which is reviewable in `Sources/Services/MenuBarInventory.swift` and `AccessibilityPermission.swift`. A report that demonstrates use beyond that subset is in scope.
- Missing hardening features (hardened runtime, notarization, sandbox, auto-update) treated purely as feature requests; some cannot be combined with the private-API mechanism.

## Risk notes and safer use

- **Accessibility is powerful.** Grant it only if you are comfortable with the app reading other apps' `AXExtrasMenuBar`. The app is open source; read `Sources/` or build it yourself if you want assurance. You can revoke the permission at any time: on macOS 27.3, remove the MenuBar Studio entry with the **−** button in System Settings → Privacy & Security → **系统与 App 保护覆盖** (System & App Protection Override; there is no per-app switch for this list). The app falls back to its limited heuristic mode.
- **Download only from this repository's Releases**, and prefer building from source if you can. Releases are ad-hoc signed and not notarized, so verify what you download and where it came from. Do not disable Gatekeeper globally.
- **Re-add the app after updating if the permission card returns.** Builds are ad-hoc signed without a stable signing identity, so rebuilding from source or installing a new release can make macOS treat the app as a new one and the existing grant may no longer apply. On macOS 27.3, remove any stale entry with the **−** button and add the new build with **+** and **覆盖系统保护 / Override System Protections**. Only grant it to a build you trust.
- **Keep the app in `/Applications`.** macOS 27 hides apps from other locations while hiding is active. MenuBar Studio pauses hiding when the app itself is outside `/Applications`, and blocks hiding when visible apps outside `/Applications` would be hidden unintentionally.
- **Use "全部显示" or quit** to release the hiding assertion. Quitting always releases it; if the app crashes, the system releases it when the process exits.
- **Review the release notes** and [CHANGELOG.md](CHANGELOG.md) before upgrading; a new macOS release may change the private API.
- **Uninstall** by quitting the app, removing `/Applications/MenuBar Studio.app`, deleting `defaults delete com.zta.MenuBarStudio` (which also clears the saved interface language, `appLanguage`), and removing the host spacing keys and the Accessibility entry if you no longer want them. Commands are in [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md#restore-defaults-and-uninstall).
- **No secrets in the repository.** The project does not accept credentials, tokens, signing identities or notarization profiles in issues, PRs or commits.

## Disclosure

We prefer coordinated disclosure. If you report privately, we will discuss a disclosure timeline with you and can credit you in the advisory and changelog if you wish. Please do not publish exploit details while a fix is being prepared.
