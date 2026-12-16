import AppKit
import SwiftUI

/// Main window subclass that activates itself *before* dispatching a mouse
/// click. Without this, the first click on an inactive window is consumed by
/// activation and does not press a button (SwiftUI controls decline the first
/// mouse), which made the permission-card buttons look dead when the user
/// returned from another app. Activating here keeps normal hit testing intact
/// and lets the same click reach the button.
final class FirstClickWindow: NSWindow {
    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown, !NSApp.isActive {
            NSApp.activate(ignoringOtherApps: true)
            makeKey()
        }
        super.sendEvent(event)
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    let model = AppModel()

    private var window: NSWindow?
    private var statusItem: NSStatusItem?
    private var languageObserver: NSObjectProtocol?

    // MARK: Lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.appearance = NSAppearance(named: .darkAqua)
        setupMainMenu()
        model.start()
        setupWindow()
        setupStatusItem()
        showWindow()
        NSApp.activate(ignoringOtherApps: true)
        languageObserver = NotificationCenter.default.addObserver(
            forName: .appLanguageDidChange,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.applyLanguageToAppKit()
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let languageObserver = languageObserver {
            NotificationCenter.default.removeObserver(languageObserver)
        }
        model.shutdown()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow()
        return true
    }

    // MARK: Main menu

    private func setupMainMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        mainMenu.addItem(appMenuItem)
        let appMenu = NSMenu()
        appMenu.addItem(
            withTitle: "关于菜单栏工坊".localized,
            action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)),
            keyEquivalent: ""
        )
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: "隐藏菜单栏工坊".localized,
            action: #selector(NSApplication.hide(_:)),
            keyEquivalent: "h"
        )
        let hideOthers = appMenu.addItem(
            withTitle: "隐藏其他".localized,
            action: #selector(NSApplication.hideOtherApplications(_:)),
            keyEquivalent: "h"
        )
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(
            withTitle: "全部显示".localized,
            action: #selector(NSApplication.unhideAllApplications(_:)),
            keyEquivalent: ""
        )
        appMenu.addItem(.separator())
        appMenu.addItem(
            withTitle: "退出菜单栏工坊".localized,
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        )
        appMenuItem.submenu = appMenu

        let windowMenuItem = NSMenuItem()
        mainMenu.addItem(windowMenuItem)
        let windowMenu = NSMenu(title: "窗口".localized)
        windowMenu.addItem(
            withTitle: "关闭窗口".localized,
            action: #selector(NSWindow.performClose(_:)),
            keyEquivalent: "w"
        )
        windowMenu.addItem(
            withTitle: "最小化".localized,
            action: #selector(NSWindow.performMiniaturize(_:)),
            keyEquivalent: "m"
        )
        windowMenuItem.submenu = windowMenu

        NSApp.mainMenu = mainMenu
        NSApp.windowsMenu = windowMenu
    }

    // MARK: Window

    private func setupWindow() {
        let root = RootView().environmentObject(model)
        let hosting = NSHostingView(rootView: root)
        hosting.frame = NSRect(x: 0, y: 0, width: 1040, height: 800)

        let window = FirstClickWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1040, height: 800),
            styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
            backing: .buffered,
            defer: false
        )
        window.title = "菜单栏工坊".localized
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.titlebarSeparatorStyle = .none
        window.isMovableByWindowBackground = true
        window.backgroundColor = NSColor(calibratedRed: 0.035, green: 0.050, blue: 0.100, alpha: 1)
        window.isOpaque = true
        window.hasShadow = true
        window.minSize = NSSize(width: 960, height: 700)
        window.isReleasedWhenClosed = false
        window.collectionBehavior = [.fullScreenPrimary]
        window.contentView = hosting

        window.setFrameAutosaveName("MenuBarStudio.MainWindow.v3")
        if !window.setFrameUsingName("MenuBarStudio.MainWindow.v3") {
            window.center()
        } else {
            // Make sure a restored frame is still comfortably on screen.
            let screen = NSScreen.main?.visibleFrame ?? NSScreen.main?.frame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
            var frame = window.frame
            if frame.width > screen.width { frame.size.width = min(1040, screen.width) }
            if frame.height > screen.height { frame.size.height = min(800, screen.height) }
            if frame.minX < screen.minX { frame.origin.x = screen.minX }
            if frame.maxX > screen.maxX { frame.origin.x = screen.maxX - frame.width }
            if frame.minY < screen.minY { frame.origin.y = screen.minY }
            if frame.maxY > screen.maxY { frame.origin.y = screen.maxY - frame.height }
            window.setFrame(frame, display: false)
        }

        self.window = window
    }

    func showWindow() {
        if window == nil {
            setupWindow()
        }
        window?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    func toggleWindow() {
        guard let window = window else {
            showWindow()
            return
        }
        if window.isVisible && window.isKeyWindow && NSApp.isActive {
            window.orderOut(nil)
        } else {
            showWindow()
        }
    }

    /// Rebuild everything AppKit owns (main menu, window title, status item
    /// tooltip/description) after a language switch. SwiftUI pages re-render
    /// on their own via `AppModel.language`.
    private func applyLanguageToAppKit() {
        setupMainMenu()
        window?.title = "菜单栏工坊".localized
        if let button = statusItem?.button {
            let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
            let image = NSImage(
                systemSymbolName: "slider.horizontal.3",
                accessibilityDescription: "菜单栏工坊".localized
            )?.withSymbolConfiguration(config)
            image?.isTemplate = true
            button.image = image
            button.toolTip = "菜单栏工坊".localized
        }
    }

    // MARK: Status item

    private func setupStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let config = NSImage.SymbolConfiguration(pointSize: 14, weight: .semibold)
            let image = NSImage(systemSymbolName: "slider.horizontal.3", accessibilityDescription: "菜单栏工坊".localized)?
                .withSymbolConfiguration(config)
            image?.isTemplate = true
            button.image = image
            button.imagePosition = .imageOnly
            button.toolTip = "菜单栏工坊".localized
            button.target = self
            button.action = #selector(statusItemClicked(_:))
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        statusItem = item
    }

    @objc private func statusItemClicked(_ sender: NSStatusBarButton) {
        if let event = NSApp.currentEvent, event.type == .rightMouseUp {
            presentStatusMenu(from: sender)
        } else {
            toggleWindow()
        }
    }

    private func presentStatusMenu(from sender: NSStatusBarButton) {
        let menu = NSMenu()
        let open = NSMenuItem(title: "打开菜单栏工坊".localized, action: #selector(menuOpen), keyEquivalent: "")
        open.target = self
        menu.addItem(open)

        if model.isHidingActive {
            let reveal = NSMenuItem(
                title: L10n.f("恢复全部隐藏图标（%1$d）", model.hiddenCount),
                action: #selector(menuReveal),
                keyEquivalent: ""
            )
            reveal.target = self
            menu.addItem(reveal)
        }

        menu.addItem(.separator())
        let quit = NSMenuItem(title: "退出菜单栏工坊".localized, action: #selector(menuQuit), keyEquivalent: "")
        quit.target = self
        menu.addItem(quit)

        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height + 6), in: sender)
    }

    @objc private func menuOpen() {
        showWindow()
    }

    @objc private func menuReveal() {
        model.revealAll()
    }

    @objc private func menuQuit() {
        NSApp.terminate(nil)
    }
}
