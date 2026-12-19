import AppKit
import SwiftUI
import XCTest
import DimAwayCore
@testable import DimAway

final class PowerModeTests: XCTestCase {
    @MainActor func testDisplayOnlyRequestDoesNotRunDuringSetup() async {
        let task = MacDisplayPower.sleepCommand()
        XCTAssertEqual(task.executableURL?.path, "/usr/bin/pmset")
        XCTAssertEqual(task.arguments, ["displaysleepnow"])
        XCTAssertFalse(task.isRunning)
    }

    @MainActor func testRemoteDefaultAndLocalModeLayout() async throws {
        _ = NSApplication.shared
        let controller = AppController()
        XCTAssertFalse(controller.maxSavings)
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        controller.session = Session(desktop: SampleDesktop(), file: file)
        await controller.session.inspect()
        controller.maxSavings = true
        XCTAssertTrue(controller.canStart)
        XCTAssertFalse(controller.displaySleep.busy)
        // Render the actual SwiftUI view without scanning or sleeping runner displays.
        let view = MainView(model: controller)
            .background(Color(red: 0.065, green: 0.074, blue: 0.125))
            .environment(\.colorScheme, .dark)
        let renderer = ImageRenderer(content: view)
        renderer.scale = 2
        let image = try XCTUnwrap(renderer.cgImage)
        XCTAssertEqual(image.width, 796)
        XCTAssertLessThan(image.height, 1480)
        if ProcessInfo.processInfo.environment["GITHUB_ACTIONS"] == "true" {
            let bitmap = NSBitmapImageRep(cgImage: image)
            let data = try XCTUnwrap(bitmap.representation(using: .png, properties: [:]))
            try data.write(to: URL(fileURLWithPath: ".build/MaxSavings.png"))
        }
    }
}
