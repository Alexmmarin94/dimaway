import AppKit
import SwiftUI
import XCTest
import DimAwayCore
@testable import DimAway

@MainActor
final class SampleDesktop: Desktop {
    var displays = [
        Display(id: 1, name: "C27F390", key: "wide", portrait: false),
        Display(id: 2, name: "MSI MP273A", key: "tall", portrait: true)
    ]
    func readBrightness(_ display: Display, alternate: Bool) async -> BrightnessProbe {
        display.id == 1 ? .sendFailed : .measured(.ddc(value: 59, maximum: 100))
    }
    func setBrightness(_ value: Brightness, on display: Display, alternate: Bool) async -> Brightness? { value }
    private var colors = [UInt32: Gamma]()
    func readGamma(_ display: Display) -> Gamma? {
        colors[display.id] ?? Gamma(red: [0, 1], green: [0, 1], blue: [0, 1])
    }
    func setGamma(_ table: Gamma, on display: Display) -> Bool {
        colors[display.id] = table
        return true
    }
    func installBlackPanel(_ display: Display) -> Bool { true }
    func beginProtection(for behavior: Blackout) -> Bool { true }
    func endProtection() {}
}

final class RemoteAccessTests: XCTestCase {
    @MainActor func testOpaquePanelCoversPortraitScreenWithNegativeOrigin() async {
        _ = NSApplication.shared
        let frame = NSRect(x: -1080, y: -300, width: 1080, height: 1920)
        let panel = MacDesktop().makeBlackPanel(frame: frame)
        XCTAssertTrue(panel.isOpaque)
        XCTAssertEqual(panel.backgroundColor, NSColor.black)
        XCTAssertEqual(panel.alphaValue, 1)
        XCTAssertEqual(panel.frame, frame)
        XCTAssertTrue(panel.contentView is WakeView)
        XCTAssertTrue(panel.collectionBehavior.contains(.canJoinAllSpaces))
        XCTAssertFalse(panel.hidesOnDeactivate)
        XCTAssertFalse(panel.isVisible)
    }

    @MainActor func testQuickTestResultsAndHelp() async throws {
        _ = NSApplication.shared
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: file) }
        let controller = AppController()
        let session = Session(desktop: SampleDesktop(), file: file)
        controller.session = session
        session.refresh(modes: ["wide": .hdmi])
        XCTAssertTrue(session.reports[0].checking)
        XCTAssertTrue(controller.canStart)
        controller.mode = .savings
        XCTAssertTrue(controller.canStart)
        controller.mode = .remote
        await session.inspect()
        await session.start(modes: [:], length: .quickTest)
        XCTAssertTrue(session.isCovered)
        await session.restore()
        XCTAssertEqual(session.phase, .idle)
        let failure = DisplayInfo(report: try XCTUnwrap(session.reports.first), mode: .automatic)
        let success = DisplayInfo(report: try XCTUnwrap(session.reports.last), mode: .automatic)
        XCTAssertTrue(failure.warning)
        XCTAssertFalse(failure.headline.contains("DDC"))
        XCTAssertTrue(failure.reason.contains("DDC/CI"))
        XCTAssertTrue(failure.hint.contains("HDMI"))
        let alternate = DisplayInfo(report: failure.report, mode: .hdmi)
        XCTAssertTrue(alternate.hint.contains(tr("Capa negra", "Black overlay")))
        XCTAssertFalse(success.warning)
        XCTAssertTrue(success.headline.contains("59% → 0% → 59%"))
        XCTAssertNil(success.suggestion)
        try render(MainView(model: controller), "RemoteAccess", width: 398)
        controller.mode = .agent
        XCTAssertTrue(controller.canStart)
        try render(MainView(model: controller), "AgentMode", width: 398)
        await session.start(modes: [:], length: .quickTest, behavior: .agent)
        XCTAssertEqual(session.phase, .active)
        XCTAssertFalse(session.isCovered)
        XCTAssertEqual(session.reports.map(\.output), [.verified, .verified])
        XCTAssertNotNil(session.agentStart)
        try render(MainView(model: controller), "AgentActive", width: 398)
        await session.restore()
        XCTAssertNil(session.agentStart)
        XCTAssertTrue(controller.canStart)
        try render(MethodGuide(), "Methods", width: 342)
        try render(DisplayInfoCard(info: failure, canConfigure: true, openSettings: {}), "MonitorHelp", width: 306)
    }

    @MainActor func testFourDisplaysScrollToTheLastRowInsideABoundedWindow() async throws {
        _ = NSApplication.shared
        let desktop = SampleDesktop()
        desktop.displays += [
            Display(id: 3, name: "Studio Display", key: "third", portrait: false),
            Display(id: 4, name: "Office Display", key: "fourth", portrait: true)
        ]
        let controller = AppController()
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        controller.session = Session(desktop: desktop, file: file)
        await controller.session.inspect()
        func findScroll(in view: NSView) -> NSScrollView? {
            if let scroll = view as? NSScrollView { return scroll }
            for child in view.subviews {
                if let found = findScroll(in: child) { return found }
            }
            return nil
        }
        for mode in [AppMode.remote, .agent] {
            controller.mode = mode
            let host = NSHostingView(rootView: MainView(model: controller)
                .environment(\.colorScheme, .dark))
            let size = host.fittingSize
            XCTAssertEqual(size.width, 398)
            XCTAssertLessThan(size.height, 740)
            let window = NSWindow(contentRect: NSRect(origin: .zero, size: size),
                                  styleMask: [.borderless], backing: .buffered, defer: false)
            defer { window.orderOut(nil) }
            window.backgroundColor = NSColor(srgbRed: 0.065, green: 0.074, blue: 0.125, alpha: 1)
            window.contentView = host
            window.orderFrontRegardless()
            host.layoutSubtreeIfNeeded()
            try await Task.sleep(for: .milliseconds(200))
            let scroll = try XCTUnwrap(findScroll(in: host))
            let document = try XCTUnwrap(scroll.documentView)
            XCTAssertGreaterThan(document.frame.height, scroll.contentSize.height)
            let bottom = document.frame.height - scroll.contentSize.height
            scroll.contentView.scroll(to: NSPoint(x: 0, y: bottom))
            scroll.reflectScrolledClipView(scroll.contentView)
            XCTAssertEqual(scroll.documentVisibleRect.maxY, document.frame.height, accuracy: 1)
            XCTAssertEqual(host.frame.height, size.height, accuracy: 1)
        }
    }

    func testDurationsAreExactAndInvalidTimesCannotBeApplied() {
        XCTAssertEqual(SessionTime(seconds: 0).length, .unlimited)
        XCTAssertEqual(SessionTime(hours: "1", minutes: "02", seconds: "03")?.length.limit, .seconds(3723))
        XCTAssertEqual(SessionTime(seconds: 3723).title, "1 h 2 min 3 s")
        XCTAssertEqual(SessionTime(hours: "", minutes: "", seconds: "5")?.seconds, 5)
        XCTAssertNil(SessionTime(hours: "0", minutes: "0", seconds: "0"))
        XCTAssertNil(SessionTime(hours: "1", minutes: "60", seconds: "0"))
        XCTAssertNil(SessionTime(hours: "-1", minutes: "30", seconds: "0"))
        XCTAssertNil(SessionTime(hours: "0", minutes: "1", seconds: "5x"))
        XCTAssertNil(SessionTime(hours: "10000", minutes: "0", seconds: "0"))
    }

    @MainActor private func render<V: View>(_ view: V, _ name: String, width: Int) throws {
        let renderer = ImageRenderer(content: view
            .background(Color(red: 0.065, green: 0.074, blue: 0.125))
            .environment(\.colorScheme, .dark))
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.cgImage)
        XCTAssertEqual(image.width, width * 2)
        XCTAssertLessThan(image.height, 1480)
        if ProcessInfo.processInfo.environment["GITHUB_ACTIONS"] == "true" {
            let bitmap = NSBitmapImageRep(cgImage: image)
            let data = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
            try data.write(to: URL(fileURLWithPath: ".build/\(name).png"))
        }
    }
}
