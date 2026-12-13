import Carbon.HIToolbox

/// Reserve plain Space only while the desktop is dark. No event tap or
/// input-monitoring permission is needed. Ignore other apps' shortcuts.
final class SpaceShortcut {
    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?
    var onRelease: (() -> Void)?

    func register() -> Bool {
        if hotKey != nil { return true }
        let target = GetApplicationEventTarget()
        var type = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: OSType(kEventHotKeyReleased))
        let status = InstallEventHandler(target, { _, event, context in
            var code = EventHotKeyID()
            guard let context, let event,
                  GetEventParameter(event, EventParamName(kEventParamDirectObject),
                                    EventParamType(typeEventHotKeyID), nil,
                                    MemoryLayout<EventHotKeyID>.size, nil, &code) == noErr,
                  code.signature == 0x44494D41, code.id == 1 else { return OSStatus(eventNotHandledErr) }
            Unmanaged<SpaceShortcut>.fromOpaque(context).takeUnretainedValue().onRelease?()
            return noErr
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard status == noErr else { return false }
        let code = EventHotKeyID(signature: 0x44494D41, id: 1)
        if RegisterEventHotKey(UInt32(kVK_Space), 0, code, target, 0, &hotKey) == noErr,
           hotKey != nil { return true }
        unregister()
        return false
    }

    func unregister() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
        hotKey = nil
        handler = nil
    }

    deinit { unregister() }
}
