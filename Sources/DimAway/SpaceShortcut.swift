import Carbon.HIToolbox
import DimAwayCore

/// Reserve plain Space in Remote access, Control-Shift-Space in Agent mode. No event tap or
/// input-monitoring permission is needed. Ignore other apps' shortcuts.
final class SpaceShortcut {
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    var onRelease: (() -> Void)?

    private(set) var registered: Blackout?
    func register(_ behavior: Blackout = .remote) -> Bool {
        if let registered { return registered == behavior }
        let target = GetApplicationEventTarget()
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: OSType(kEventHotKeyReleased))
        let status = InstallEventHandler(target, { _, event, context in
            var code = EventHotKeyID()
            guard let context, let event,
                  GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                    EventParamType(typeEventHotKeyID), nil,
                                    MemoryLayout<EventHotKeyID>.size, nil, &code) == noErr,
                  code.signature == 0x44494D41 else { return OSStatus(eventNotHandledErr) }
            let shortcut = Unmanaged<SpaceShortcut>.fromOpaque(context).takeUnretainedValue()
            guard let mode = shortcut.registered, code.id == (mode == .agent ? 2 : 1) else {
                return OSStatus(eventNotHandledErr)
            }
            shortcut.onRelease?()
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard status == noErr else { return false }
        let code = EventHotKeyID(signature: 0x44494D41, id: behavior == .agent ? 2 : 1)
        let modifiers = behavior == .agent ? UInt32(controlKey | shiftKey) : 0
        if RegisterEventHotKey(UInt32(kVK_Space), modifiers, code, target, 0, &hotKey) == noErr,
           hotKey != nil { registered = behavior; return true }
        unregister()
        return false
    }

    func unregister() {
        registered = nil
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        hotKey = nil
        handler = nil
    }

    deinit { unregister() }
}
