import AppKit
import ApplicationServices
import AVFoundation
import CoreMedia
import ScreenCaptureKit

/// One pinned window: owns the floating `MirrorPanel`, the ScreenCaptureKit
/// stream that feeds it, and the accessibility observer that keeps the mirror
/// aligned with the real window. When the real window or its app goes away, it
/// reports back through `onClosed`.
final class PinnedWindow: NSObject {

    let target: TargetWindow
    var onClosed: (() -> Void)?

    var windowID: CGWindowID { target.windowID }
    var appName: String { target.appName }
    var isClickThrough: Bool { panel?.isClickThrough ?? false }
    private(set) var opacity: Double = 1.0

    private var panel: MirrorPanel?
    private var stream: SCStream?
    private var axObserver: AXObserver?
    private let captureQueue = DispatchQueue(label: "com.aloft.capture")
    private var userDetached = false
    private var didRetry = false

    init(target: TargetWindow) {
        self.target = target
    }

    // MARK: Lifecycle

    func start() {
        let frame = AX.topLeftFrame(of: target.axWindow).map(AX.appKitRect(fromTopLeft:)) ?? Self.fallbackFrame
        let panel = MirrorPanel(title: target.appName, contentRect: frame)
        panel.mirrorDelegate = self
        panel.delegate = self
        panel.orderFrontRegardless()
        self.panel = panel

        startCapture()
        startTracking()
    }

    func stop() {
        if let stream = stream {
            stream.stopCapture { _ in }
            self.stream = nil
        }
        if let obs = axObserver {
            CFRunLoopRemoveSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(obs), .defaultMode)
            axObserver = nil
        }
        panel?.orderOut(nil)
        panel = nil
    }

    func setOpacity(_ value: Double) {
        opacity = value
        panel?.setOpacity(value)
    }

    func setClickThrough(_ enabled: Bool) {
        panel?.setClickThrough(enabled)
    }

    private static var fallbackFrame: NSRect {
        let screen = NSScreen.main?.visibleFrame ?? NSRect(x: 0, y: 0, width: 1440, height: 900)
        let size = NSSize(width: 480, height: 320)
        return NSRect(x: screen.midX - size.width / 2, y: screen.midY - size.height / 2,
                      width: size.width, height: size.height)
    }

    // MARK: Capture

    private func startCapture() {
        SCShareableContent.getExcludingDesktopWindows(false, onScreenWindowsOnly: false) { [weak self] content, error in
            guard let self = self else { return }
            guard let content = content,
                  let scWindow = content.windows.first(where: { $0.windowID == self.target.windowID }) else {
                DispatchQueue.main.async { self.handleCaptureUnavailable() }
                return
            }
            self.configureAndStart(with: scWindow)
        }
    }

    private func configureAndStart(with scWindow: SCWindow) {
        let filter = SCContentFilter(desktopIndependentWindow: scWindow)

        let scale: CGFloat
        if #available(macOS 14.0, *) {
            scale = CGFloat(filter.pointPixelScale)
        } else {
            scale = NSScreen.main?.backingScaleFactor ?? 2.0
        }

        let config = SCStreamConfiguration()
        config.pixelFormat = kCVPixelFormatType_32BGRA
        config.colorSpaceName = CGColorSpace.sRGB
        config.showsCursor = false
        config.capturesAudio = false
        config.minimumFrameInterval = CMTime(value: 1, timescale: 60)
        config.width = max(2, Int(scWindow.frame.width * scale))
        config.height = max(2, Int(scWindow.frame.height * scale))

        let stream = SCStream(filter: filter, configuration: config, delegate: self)
        do {
            try stream.addStreamOutput(self, type: .screen, sampleHandlerQueue: captureQueue)
            stream.startCapture { [weak self] error in
                if let error = error {
                    NSLog("Aloft: startCapture failed: \(error.localizedDescription)")
                    DispatchQueue.main.async { self?.handleCaptureUnavailable() }
                }
            }
            self.stream = stream
            DispatchQueue.main.async { self.panel?.setSourceAspect(scWindow.frame.size) }
        } catch {
            NSLog("Aloft: addStreamOutput failed: \(error.localizedDescription)")
            DispatchQueue.main.async { self.handleCaptureUnavailable() }
        }
    }

    /// The window might not be shareable yet right after granting Screen
    /// Recording. Retry once, then give up.
    private func handleCaptureUnavailable() {
        if !didRetry {
            didRetry = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { [weak self] in self?.startCapture() }
        } else {
            NSSound.beep()
            onClosed?()
        }
    }

    // MARK: Accessibility tracking

    private func startTracking() {
        var observer: AXObserver?
        let callback: AXObserverCallback = { _, _, notification, refcon in
            guard let refcon = refcon else { return }
            let this = Unmanaged<PinnedWindow>.fromOpaque(refcon).takeUnretainedValue()
            let note = notification as String
            DispatchQueue.main.async {
                if note == kAXUIElementDestroyedNotification as String {
                    this.onClosed?()
                } else {
                    this.syncFrameFromSource()
                }
            }
        }

        guard AXObserverCreate(target.pid, callback, &observer) == .success, let obs = observer else { return }
        let refcon = Unmanaged.passUnretained(self).toOpaque()
        for note in [kAXWindowMovedNotification, kAXWindowResizedNotification, kAXUIElementDestroyedNotification] {
            AXObserverAddNotification(obs, target.axWindow, note as CFString, refcon)
        }
        CFRunLoopAddSource(CFRunLoopGetMain(), AXObserverGetRunLoopSource(obs), .defaultMode)
        axObserver = obs
    }

    private func syncFrameFromSource() {
        guard !userDetached, let panel = panel,
              let axRect = AX.topLeftFrame(of: target.axWindow) else { return }
        let frame = AX.appKitRect(fromTopLeft: axRect)
        panel.isProgrammaticMove = true
        panel.setFrame(frame, display: true)
        panel.setSourceAspect(axRect.size)
        panel.isProgrammaticMove = false
    }

    private func activateSource() {
        if let app = NSRunningApplication(processIdentifier: target.pid) {
            if #available(macOS 14.0, *) {
                app.activate()
            } else {
                app.activate(options: [.activateIgnoringOtherApps])
            }
        }
        AXUIElementPerformAction(target.axWindow, kAXRaiseAction as CFString)
    }
}

// MARK: - SCStreamOutput / SCStreamDelegate

extension PinnedWindow: SCStreamOutput, SCStreamDelegate {

    func stream(_ stream: SCStream, didOutputSampleBuffer sampleBuffer: CMSampleBuffer, of type: SCStreamOutputType) {
        guard type == .screen, sampleBuffer.isValid,
              let attachments = CMSampleBufferGetSampleAttachmentsArray(sampleBuffer, createIfNecessary: false) as? [[SCStreamFrameInfo: Any]],
              let info = attachments.first,
              let statusRaw = info[.status] as? Int,
              let status = SCFrameStatus(rawValue: statusRaw),
              status == .complete else { return }

        guard let layer = panel?.displayLayer else { return }
        if #available(macOS 14.0, *) {
            let renderer = layer.sampleBufferRenderer
            if renderer.status == .failed { renderer.flush() }
            renderer.enqueue(sampleBuffer)
        } else {
            if layer.status == .failed { layer.flush() }
            layer.enqueue(sampleBuffer)
        }
    }

    func stream(_ stream: SCStream, didStopWithError error: Error) {
        NSLog("Aloft: stream stopped: \(error.localizedDescription)")
        DispatchQueue.main.async { [weak self] in self?.onClosed?() }
    }
}

// MARK: - MirrorPanelDelegate

extension PinnedWindow: MirrorPanelDelegate {
    func mirrorPanelDidClickBody(_ panel: MirrorPanel) { activateSource() }
    func mirrorPanelDidRequestClose(_ panel: MirrorPanel) { onClosed?() }
    func mirrorPanel(_ panel: MirrorPanel, didChangeOpacity value: Double) { opacity = value }
    func mirrorPanel(_ panel: MirrorPanel, didSetClickThrough enabled: Bool) {}
    func mirrorPanelUserDidMove(_ panel: MirrorPanel) { userDetached = true }
}

// MARK: - NSWindowDelegate

extension PinnedWindow: NSWindowDelegate {
    func windowDidMove(_ notification: Notification) {
        guard let panel = panel, !panel.isProgrammaticMove else { return }
        userDetached = true
    }
    func windowDidResize(_ notification: Notification) {
        guard let panel = panel, !panel.isProgrammaticMove else { return }
        userDetached = true
    }
}
