import AppKit
import Carbon.HIToolbox
import XCTest
@testable import DimAway

final class SpaceShortcutTests: XCTestCase {
    // Exercise the real Carbon registration and dispatch without synthesizing
    // system keystrokes, changing window focus or requiring Accessibility.
    @MainActor func testReleaseWithoutFocusedWindowAndUnregister() async throws {
        _ = NSApplication.shared
        let shortcut = RecoveryShortcuts()
        var restores = 0
        shortcut.onRelease = { restores += 1 }
        guard shortcut.register() else {
            throw XCTSkip("Global Space unavailable here. WakeView receives local keys instead.")
        }
        defer { shortcut.unregister() }
        var reference: EventRef?
        XCTAssertEqual(CreateEvent(nil, OSType(kEventClassKeyboard), OSType(kEventHotKeyReleased),
                                   GetCurrentEventTime(), 0, &reference), noErr)
        let event = try XCTUnwrap(reference)
        defer { ReleaseEvent(event) }
        func send(signature: OSType) {
            var id = EventHotKeyID(signature: signature, id: 1)
            XCTAssertEqual(SetEventParameter(event, EventParamName(kEventParamDirectObject),
                                             EventParamType(typeEventHotKeyID),
                                             MemoryLayout<EventHotKeyID>.size, &id), noErr)
            _ = SendEventToEventTarget(event, GetApplicationEventTarget())
        }
        send(signature: 0x54455354)
        XCTAssertEqual(restores, 0)
        send(signature: 0x44494D41)
        XCTAssertEqual(restores, 1)
        shortcut.unregister()
        send(signature: 0x44494D41)
        XCTAssertEqual(restores, 1)
    }
}
