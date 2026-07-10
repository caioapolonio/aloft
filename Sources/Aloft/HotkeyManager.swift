import AppKit
import Carbon.HIToolbox

/// Registers two system-wide hotkeys via the Carbon Hot Key API. This API is
/// technically deprecated but has no modern replacement and is what every
/// hotkey library ultimately calls. Global hotkeys need no special permission.
///
/// Defaults: ⌥P pins the frontmost window, ⌥U unpins the most recent one.
final class HotkeyManager {

    var onPin: (() -> Void)?
    var onUnpin: (() -> Void)?

    private var handlerRef: EventHandlerRef?
    private var hotKeyRefs: [EventHotKeyRef?] = []
    private static let signature: OSType = 0x414C4654 // 'ALFT'

    private enum ID: UInt32 { case pin = 1, unpin = 2 }

    func register() {
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                      eventKind: UInt32(kEventHotKeyPressed))

        InstallEventHandler(GetApplicationEventTarget(), { _, event, userData -> OSStatus in
            guard let event = event, let userData = userData else { return noErr }
            var hkID = EventHotKeyID()
            GetEventParameter(event, EventParamName(kEventParamDirectObject),
                              EventParamType(typeEventHotKeyID), nil,
                              MemoryLayout<EventHotKeyID>.size, nil, &hkID)
            let manager = Unmanaged<HotkeyManager>.fromOpaque(userData).takeUnretainedValue()
            switch hkID.id {
            case ID.pin.rawValue:   DispatchQueue.main.async { manager.onPin?() }
            case ID.unpin.rawValue: DispatchQueue.main.async { manager.onUnpin?() }
            default: break
            }
            return noErr
        }, 1, &eventType, Unmanaged.passUnretained(self).toOpaque(), &handlerRef)

        registerHotKey(keyCode: UInt32(kVK_ANSI_P), id: .pin)
        registerHotKey(keyCode: UInt32(kVK_ANSI_U), id: .unpin)
    }

    private func registerHotKey(keyCode: UInt32, id: ID) {
        var ref: EventHotKeyRef?
        let hkID = EventHotKeyID(signature: Self.signature, id: id.rawValue)
        let status = RegisterEventHotKey(keyCode, UInt32(optionKey), hkID,
                                         GetApplicationEventTarget(), 0, &ref)
        if status == noErr { hotKeyRefs.append(ref) }
    }

    deinit {
        hotKeyRefs.forEach { if let r = $0 { UnregisterEventHotKey(r) } }
        if let h = handlerRef { RemoveEventHandler(h) }
    }
}
