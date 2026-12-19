import AppKit
import Carbon.HIToolbox
import ScreenCaptureKit
import XCTest
import DimAwayCore
@testable import DimAway

private final class AgentTarget: NSView {
    var clicks = 0
    var spaces = 0
    override var acceptsFirstResponder: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) { clicks += 1; needsDisplay = true }
    override func keyDown(with event: NSEvent) {
        if event.keyCode == UInt16(kVK_Space) { spaces += 1 }
    }
    override func draw(_ dirtyRect: NSRect) {
        (clicks == 0 ? NSColor.red : NSColor.green).setFill()
        bounds.fill()
    }
}

final class AgentOutputTests: XCTestCase {
    @MainActor func testAgentShortcutLeavesUnmodifiedSpaceAvailable() async throws {
        _ = NSApplication.shared
        let agent = RecoveryShortcuts()
        let plain = RecoveryShortcuts()
        XCTAssertTrue(agent.register(.agent))
        defer { agent.unregister(); plain.unregister() }
        XCTAssertEqual(agent.registered, .agent)
        XCTAssertTrue(plain.register(.remote))
        var restores = 0
        agent.onRelease = { restores += 1 }
        var reference: EventRef?
        XCTAssertEqual(CreateEvent(nil, OSType(kEventClassKeyboard), OSType(kEventHotKeyReleased),
                                   GetCurrentEventTime(), 0, &reference), noErr)
        let event = try XCTUnwrap(reference)
        defer { ReleaseEvent(event) }
        func send(_ number: UInt32) {
            var id = EventHotKeyID(signature: 0x44494D41, id: number)
            XCTAssertEqual(SetEventParameter(event, EventParamName(kEventParamDirectObject),
                                             EventParamType(typeEventHotKeyID),
                                             MemoryLayout<EventHotKeyID>.size, &id), noErr)
            _ = SendEventToEventTarget(event, GetApplicationEventTarget())
        }
        send(1)
        XCTAssertEqual(restores, 0)
        send(2)
        XCTAssertEqual(restores, 1)
        agent.unregister()
        send(2)
        XCTAssertEqual(restores, 1)
    }

    @MainActor func testEscapeBurstIsAgentOnlyAndResetsBetweenSessions() async throws {
        _ = NSApplication.shared
        let shortcut = RecoveryShortcuts()
        defer { shortcut.unregister() }
        var restores = 0
        shortcut.onRelease = { restores += 1 }
        func send(_ i: Int, down: Bool = false) throws {
            var reference: EventRef?
            let kind = down ? kEventHotKeyPressed : kEventHotKeyReleased
            XCTAssertEqual(CreateEvent(nil, OSType(kEventClassKeyboard), OSType(kind),
                                       200 + Double(i) * 0.1, 0, &reference), noErr)
            let event = try XCTUnwrap(reference)
            defer { ReleaseEvent(event) }
            var id = EventHotKeyID(signature: 0x44494D41, id: 3)
            XCTAssertEqual(SetEventParameter(event, EventParamName(kEventParamDirectObject),
                                             EventParamType(typeEventHotKeyID),
                                             MemoryLayout<EventHotKeyID>.size, &id), noErr)
            _ = SendEventToEventTarget(event, GetApplicationEventTarget())
        }
        XCTAssertTrue(shortcut.register(.agent))
        for i in 1...4 { try send(i) }
        XCTAssertEqual(restores, 0)
        shortcut.unregister()
        XCTAssertTrue(shortcut.register(.agent))
        for i in 5...12 { try send(i, down: true) }
        for i in 13...16 { try send(i) }
        XCTAssertEqual(restores, 0)
        try send(17)
        XCTAssertEqual(restores, 1)
        shortcut.unregister()
        XCTAssertTrue(shortcut.register(.remote))
        for i in 18...22 { try send(i) }
        XCTAssertEqual(restores, 1)
    }

    // Only on a disposable hosted Mac. Target our own test window, never
    // request a full desktop capture, and never write any monitor brightness.
    @MainActor func testHostedMacOutputAndWindowCapture() async throws {
        let env = ProcessInfo.processInfo.environment
        guard env["DIMAWAY_OUTPUT_TEST"] == "1", env["RUNNER_ENVIRONMENT"] == "github-hosted",
              #available(macOS 14.4, *) else { throw XCTSkip("Requires the disposable macOS runner") }
        _ = NSApplication.shared
        let mac = MacDesktop()
        guard mac.displays.count == 1, let screen = mac.displays.first, let key = screen.key else {
            throw XCTSkip("Runner requires one identifiable virtual display")
        }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let session = Session(desktop: mac, file: file)
        let window = NSWindow(contentRect: NSRect(x: 80, y: 80, width: 240, height: 180),
                              styleMask: [.titled], backing: .buffered, defer: false)
        let target = AgentTarget(frame: NSRect(x: 0, y: 0, width: 240, height: 180))
        window.contentView = target
        window.makeKeyAndOrderFront(nil)
        window.makeFirstResponder(target)
        window.displayIfNeeded()
        defer { window.orderOut(nil) }
        let initialWindows = NSApp.windows.filter(\.isVisible).count
        let original = mac.readGamma(screen)
        await session.start(modes: [key: .visual], length: .quickTest, behavior: .agent)
        guard session.phase == .active else {
            XCTAssertEqual(session.phase, .idle)
            XCTAssertEqual(session.problem, .agentOutput)
            throw XCTSkip("Virtual display cannot verify gamma: \(String(describing: session.reports.first?.output))")
        }
        do {
            XCTAssertTrue(mac.readGamma(screen)?.isBlack == true)
            XCTAssertEqual(NSApp.windows.filter(\.isVisible).count, initialWindows)
            @MainActor func sampleWindow() async throws -> NSColor {
                try await Task.sleep(for: .milliseconds(300))
                let content = try await SCShareableContent.currentProcess
                let source = try XCTUnwrap(content.windows.first { $0.windowID == CGWindowID(window.windowNumber) })
                let filter = SCContentFilter(desktopIndependentWindow: source)
                let config = SCStreamConfiguration()
                config.width = 240
                config.height = 180
                config.showsCursor = false
                let capture = try await SCScreenshotManager.captureImage(contentFilter: filter, configuration: config)
                return try XCTUnwrap(NSBitmapImageRep(cgImage: capture).colorAt(x: 120, y: 90)?.usingColorSpace(.deviceRGB))
            }
            let initial = try await sampleWindow()
            XCTAssertGreaterThan(initial.redComponent, 0.6)
            XCTAssertLessThan(initial.greenComponent, 0.3)
            for count in 1...2 {
                let click = try XCTUnwrap(NSEvent.mouseEvent(with: .leftMouseDown, location: NSPoint(x: 100, y: 90),
                    modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber, context: nil, eventNumber: count, clickCount: count, pressure: 1))
                window.sendEvent(click)
                let release = try XCTUnwrap(NSEvent.mouseEvent(with: .leftMouseUp, location: NSPoint(x: 100, y: 90),
                    modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                    windowNumber: window.windowNumber, context: nil, eventNumber: count, clickCount: count, pressure: 0))
                window.sendEvent(release)
            }
            let space = try XCTUnwrap(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [],
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, characters: " ", charactersIgnoringModifiers: " ", isARepeat: false, keyCode: UInt16(kVK_Space)))
            window.sendEvent(space)
            XCTAssertEqual(target.clicks, 2)
            XCTAssertEqual(target.spaces, 1)
            window.displayIfNeeded()
            let pixel = try await sampleWindow()
            XCTAssertGreaterThan(pixel.greenComponent, 0.6)
            XCTAssertLessThan(pixel.redComponent, 0.3)
            XCTAssertEqual(session.phase, .active)
            XCTAssertTrue(mac.readGamma(screen)?.isBlack == true)
        } catch {
            await session.restore()
            XCTAssertEqual(session.phase, .idle)
            throw error
        }
        await session.restore()
        XCTAssertEqual(session.phase, .idle)
        XCTAssertTrue(original?.matches(mac.readGamma(screen)) == true)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }
}
