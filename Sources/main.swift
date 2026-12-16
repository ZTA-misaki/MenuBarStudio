import AppKit

// Top-level code is not MainActor-isolated in Swift 5 mode; hop onto the main
// actor explicitly before creating the UI delegate.
MainActor.assumeIsolated {
    let application = NSApplication.shared
    let appDelegate = AppDelegate()
    application.delegate = appDelegate
    application.setActivationPolicy(.regular)
    application.run()
}
