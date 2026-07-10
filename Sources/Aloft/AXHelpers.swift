import AppKit
import ApplicationServices

// MARK: - Private API bridge

/// `_AXUIElementGetWindow` is a private, undocumented function in the HIServices
/// framework that returns the CoreGraphics window id (`CGWindowID`) backing an
/// accessibility element. It is the standard way (used by AltTab, yabai,
/// PinWindow, ...) to bridge the Accessibility world to ScreenCaptureKit, which
/// addresses windows by `CGWindowID`. There is no public equivalent.
private let _AXUIElementGetWindow: (@convention(c) (AXUIElement, UnsafeMutablePointer<CGWindowID>) -> AXError)? = {
    guard let handle = dlopen(nil, RTLD_NOW) else { return nil }
    guard let sym = dlsym(handle, "_AXUIElementGetWindow") else { return nil }
    return unsafeBitCast(sym, to: (@convention(c) (AXUIElement, UnsafeMutablePointer<CGWindowID>) -> AXError).self)
}()

enum AX {

    /// Resolve the `CGWindowID` for an accessibility window element.
    static func windowID(for axWindow: AXUIElement) -> CGWindowID? {
        guard let fn = _AXUIElementGetWindow else { return nil }
        var wid: CGWindowID = 0
        return fn(axWindow, &wid) == .success ? wid : nil
    }

    /// Read an AX element's frame in *accessibility* coordinates: a top-left
    /// origin global space where y grows downward.
    static func topLeftFrame(of window: AXUIElement) -> CGRect? {
        var posRef: CFTypeRef?
        var sizeRef: CFTypeRef?
        guard AXUIElementCopyAttributeValue(window, kAXPositionAttribute as CFString, &posRef) == .success,
              AXUIElementCopyAttributeValue(window, kAXSizeAttribute as CFString, &sizeRef) == .success,
              let posVal = posRef, let sizeVal = sizeRef,
              CFGetTypeID(posVal) == AXValueGetTypeID(),
              CFGetTypeID(sizeVal) == AXValueGetTypeID()
        else { return nil }

        var point = CGPoint.zero
        var size = CGSize.zero
        AXValueGetValue(posVal as! AXValue, .cgPoint, &point)
        AXValueGetValue(sizeVal as! AXValue, .cgSize, &size)
        guard size.width > 0, size.height > 0 else { return nil }
        return CGRect(origin: point, size: size)
    }

    /// The height of the primary display (the one that owns the menu bar and
    /// whose top-left is the origin of accessibility global coordinates).
    static var primaryScreenHeight: CGFloat {
        let primary = NSScreen.screens.first(where: { $0.frame.origin == .zero }) ?? NSScreen.main
        return primary?.frame.height ?? 0
    }

    /// Convert an accessibility (top-left origin) rect to an AppKit (bottom-left
    /// origin) rect suitable for `NSWindow.setFrame(_:display:)`.
    static func appKitRect(fromTopLeft axRect: CGRect) -> NSRect {
        let flippedY = primaryScreenHeight - axRect.origin.y - axRect.height
        return NSRect(x: axRect.origin.x, y: flippedY, width: axRect.width, height: axRect.height)
    }
}
