import Carbon.HIToolbox
import DimAwayCore

/// Register only the shortcuts we need. No keyboard listener or event tap.
final class RecoveryShortcuts {
    private enum Key: UInt32 {
        case space = 1, agentBackup, escape
    }

    private var hotKeys: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?
    private var escapes = EscapeSequence()
    private(set) var registered: Blackout?
    var onRelease: (() -> Void)?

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
                  code.signature == 0x44494D41, let key = Key(rawValue: code.id) else {
                return OSStatus(eventNotHandledErr)
            }
            let shortcuts = Unmanaged<RecoveryShortcuts>.fromOpaque(context).takeUnretainedValue()
            return shortcuts.handle(key, time: GetEventTime(event))
        }, 1, &type, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard status == noErr else { return false }

        let keys: [Key] = behavior == .agent ? [.agentBackup, .escape] : [.space]
        for key in keys {
            let code = EventHotKeyID(signature: 0x44494D41, id: key.rawValue)
            let modifiers = key == .agentBackup ? UInt32(controlKey | shiftKey) : 0
            let virtualKey = key == .escape ? kVK_Escape : kVK_Space
            var reference: EventHotKeyRef?
            guard RegisterEventHotKey(UInt32(virtualKey), modifiers, code, target, 0, &reference) == noErr,
                  let reference else {
                unregister()
                return false
            }
            hotKeys.append(reference)
        }
        registered = behavior
        return true
    }

    private func handle(_ key: Key, time: EventTime) -> OSStatus {
        switch (registered, key) {
        case (.agent, .escape):
            guard escapes.release(at: time) else { return noErr }
        case (.agent, .agentBackup), (.remote, .space): break
        default: return OSStatus(eventNotHandledErr)
        }
        onRelease?()
        return noErr
    }

    func unregister() {
        registered = nil
        escapes = EscapeSequence()
        for hotKey in hotKeys { UnregisterEventHotKey(hotKey) }
        hotKeys.removeAll()
        if let handler { RemoveEventHandler(handler) }
        handler = nil
    }

    deinit { unregister() }
}
