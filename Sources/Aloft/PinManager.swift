import AppKit

/// Central store of active pins. Owns creation/teardown and enforces the
/// permission gate before anything is captured.
final class PinManager {
    static let shared = PinManager()
    private init() {}

    private(set) var pins: [PinnedWindow] = []
    var onChange: (() -> Void)?

    var hasPins: Bool { !pins.isEmpty }

    /// Result of attempting to pin, so the UI can react (e.g. prompt).
    enum PinResult { case pinned, alreadyPinned, needsScreenRecording, needsAccessibility, noWindow }

    @discardableResult
    func pinFrontmost() -> PinResult {
        guard Permissions.hasScreenRecording else {
            Permissions.requestScreenRecording()
            return .needsScreenRecording
        }
        guard Permissions.hasAccessibility else {
            Permissions.requestAccessibility()
            return .needsAccessibility
        }
        guard let target = WindowResolver.frontmostWindow() else {
            NSSound.beep()
            return .noWindow
        }
        if pins.contains(where: { $0.windowID == target.windowID }) { return .alreadyPinned }

        let pin = PinnedWindow(target: target)
        pin.onClosed = { [weak self, weak pin] in
            guard let self = self, let pin = pin else { return }
            self.unpin(pin)
        }
        pins.append(pin)
        pin.start()
        changed()
        return .pinned
    }

    func unpin(_ pin: PinnedWindow) {
        guard pins.contains(where: { $0 === pin }) else { return }
        pin.onClosed = nil
        pin.stop()
        pins.removeAll { $0 === pin }
        changed()
    }

    func unpinLast() {
        guard let last = pins.last else { NSSound.beep(); return }
        unpin(last)
    }

    func unpinAll() {
        pins.forEach { $0.onClosed = nil; $0.stop() }
        pins.removeAll()
        changed()
    }

    func handleAppTerminated(pid: pid_t) {
        pins.filter { $0.target.pid == pid }.forEach { unpin($0) }
    }

    private func changed() { onChange?() }
}
