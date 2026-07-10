import AppKit
import ApplicationServices

/// Snapshot of a target window we can pin.
struct TargetWindow {
    let pid: pid_t
    let bundleID: String?
    let appName: String
    let axWindow: AXUIElement
    let windowID: CGWindowID
}

enum WindowResolver {

    /// The most recent app that was frontmost *other than us*. Kept up to date by
    /// `AppDelegate` observing workspace activations. Used when the user pins via
    /// the menu, which momentarily makes Aloft itself the frontmost app.
    static var lastActiveApp: NSRunningApplication?

    /// Resolve the focused window of whichever app the user is actually working
    /// in right now.
    static func frontmostWindow() -> TargetWindow? {
        let ownPID = getpid()
        var app = NSWorkspace.shared.frontmostApplication
        if app == nil || app?.processIdentifier == ownPID {
            app = lastActiveApp
        }
        guard let app = app, app.processIdentifier != ownPID else { return nil }
        return window(for: app)
    }

    private static func window(for app: NSRunningApplication) -> TargetWindow? {
        let pid = app.processIdentifier
        let axApp = AXUIElementCreateApplication(pid)

        let axWindow = focusedWindow(of: axApp) ?? firstWindow(of: axApp)
        guard let win = axWindow, let wid = AX.windowID(for: win) else { return nil }

        return TargetWindow(pid: pid,
                            bundleID: app.bundleIdentifier,
                            appName: app.localizedName ?? "App",
                            axWindow: win,
                            windowID: wid)
    }

    private static func focusedWindow(of axApp: AXUIElement) -> AXUIElement? {
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXFocusedWindowAttribute as CFString, &ref) == .success,
              let value = ref, CFGetTypeID(value) == AXUIElementGetTypeID()
        else { return nil }
        return (value as! AXUIElement)
    }

    private static func firstWindow(of axApp: AXUIElement) -> AXUIElement? {
        var ref: CFTypeRef?
        guard AXUIElementCopyAttributeValue(axApp, kAXWindowsAttribute as CFString, &ref) == .success,
              let array = ref as? [AXUIElement]
        else { return nil }
        // Skip minimized windows if possible; otherwise take the first.
        return array.first
    }
}
