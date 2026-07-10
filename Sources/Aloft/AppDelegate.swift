import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {

    private var statusBar: StatusBarController?
    private let hotkeys = HotkeyManager()

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusBar = StatusBarController()

        hotkeys.onPin = { PinManager.shared.pinFrontmost() }
        hotkeys.onUnpin = { PinManager.shared.unpinLast() }
        hotkeys.register()

        // Seed and then track the last non-Aloft frontmost app, so pinning
        // from the menu (which can momentarily focus us) targets the right app.
        let ownPID = getpid()
        if let front = NSWorkspace.shared.frontmostApplication, front.processIdentifier != ownPID {
            WindowResolver.lastActiveApp = front
        }
        let nc = NSWorkspace.shared.notificationCenter
        nc.addObserver(self, selector: #selector(appActivated(_:)),
                       name: NSWorkspace.didActivateApplicationNotification, object: nil)
        nc.addObserver(self, selector: #selector(appTerminated(_:)),
                       name: NSWorkspace.didTerminateApplicationNotification, object: nil)
    }

    @objc private func appActivated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication,
              app.processIdentifier != getpid() else { return }
        WindowResolver.lastActiveApp = app
    }

    @objc private func appTerminated(_ note: Notification) {
        guard let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
        PinManager.shared.handleAppTerminated(pid: app.processIdentifier)
    }

    func applicationSupportsSecureRestorableState(_ app: NSApplication) -> Bool { true }
}
