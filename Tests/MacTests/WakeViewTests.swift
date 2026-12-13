import AppKit
import XCTest
@testable import DimAway

final class WakeViewTests: XCTestCase {
    @MainActor func testPlainSpaceAloneRestoresOnRelease() async throws {
        _ = NSApplication.shared
        let view = WakeView(frame: .zero)
        var restores = 0
        view.onWake = { restores += 1 }
        func space(_ type: NSEvent.EventType) throws -> NSEvent {
            try XCTUnwrap(NSEvent.keyEvent(with: type, location: .zero, modifierFlags: [],
                                           timestamp: 1, windowNumber: 0, context: nil,
                                           characters: " ", charactersIgnoringModifiers: " ",
                                           isARepeat: false, keyCode: 49))
        }
        view.keyDown(with: try space(.keyDown))
        XCTAssertEqual(restores, 0)
        view.keyUp(with: try space(.keyUp))
        XCTAssertEqual(restores, 1)
    }

    @MainActor func testTwoSeparateRemoteClicksRestoreOnSecondRelease() async throws {
        _ = NSApplication.shared
        let view = WakeView(frame: NSRect(x: 0, y: 0, width: 320, height: 240))
        var restores = 0
        view.onWake = { restores += 1 }
        for i in 0..<2 {
            let time = 10.0 + Double(i) * NSEvent.doubleClickInterval / 2
            func event(_ type: NSEvent.EventType) throws -> NSEvent {
                try XCTUnwrap(NSEvent.mouseEvent(with: type, location: NSPoint(x: 80, y: 90),
                                                 modifierFlags: [], timestamp: time,
                                                 windowNumber: 0, context: nil,
                                                 eventNumber: i, clickCount: 1, pressure: 1))
            }
            let down = try event(.leftMouseDown)
            XCTAssertTrue(view.acceptsFirstMouse(for: down))
            view.mouseDown(with: down)
            XCTAssertEqual(restores, 0)
            view.mouseUp(with: try event(.leftMouseUp))
        }
        XCTAssertEqual(restores, 1)
    }
}
