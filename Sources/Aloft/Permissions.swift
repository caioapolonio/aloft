import AppKit
import ApplicationServices
import CoreGraphics

/// Thin wrappers around the two TCC permissions the mirror pipeline needs:
/// Screen Recording (for ScreenCaptureKit) and Accessibility (to locate and
/// track the target window).
enum Permissions {

    // MARK: Accessibility

    static var hasAccessibility: Bool { AXIsProcessTrusted() }

    /// Triggers the system prompt (once) and returns the current trust state.
    @discardableResult
    static func requestAccessibility() -> Bool {
        let key = kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String
        return AXIsProcessTrustedWithOptions([key: true] as CFDictionary)
    }

    // MARK: Screen Recording

    static var hasScreenRecording: Bool { CGPreflightScreenCaptureAccess() }

    /// Triggers the system prompt. The very first ScreenCaptureKit query also
    /// triggers it, but calling this makes the onboarding explicit.
    @discardableResult
    static func requestScreenRecording() -> Bool { CGRequestScreenCaptureAccess() }

    // MARK: Settings deep-links

    static func openAccessibilitySettings() { open("Accessibility") }
    static func openScreenRecordingSettings() { open("ScreenCapture") }

    private static func open(_ anchor: String) {
        let urls = [
            "x-apple.systempreferences:com.apple.preference.security?Privacy_\(anchor)",
            "x-apple.systempreferences:com.apple.settings.PrivacySecurity.extension?Privacy_\(anchor)"
        ]
        for string in urls {
            if let url = URL(string: string), NSWorkspace.shared.open(url) { return }
        }
    }
}
