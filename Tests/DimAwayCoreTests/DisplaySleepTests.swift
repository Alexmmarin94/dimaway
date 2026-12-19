import XCTest
@testable import DimAwayCore

@MainActor
private final class FakePower: DisplayPower {
    var held = false
    var allowHold = true
    var allowSleep = true
    var events = [String]()
    func holdSystemAwake() -> Bool {
        events.append("hold")
        held = allowHold
        return held
    }
    func requestDisplaySleep() -> Bool {
        XCTAssertTrue(held)
        events.append("sleep")
        return allowSleep
    }
    func requestWake() { events.append("wake") }
    func releaseSystem() {
        XCTAssertTrue(held)
        held = false
        events.append("release")
    }
}

final class DisplaySleepTests: XCTestCase {
    @MainActor func testUnlimitedAvailableFirstAndAfterEveryWake() async {
        let power = FakePower()
        let mode = DisplaySleep(power: power)
        for _ in 0..<2 {
            mode.start(length: .unlimited)
            XCTAssertTrue(power.held)
            mode.didSleep()
            mode.expired()
            XCTAssertEqual(mode.phase, .sleeping)
            mode.didWake()
            XCTAssertEqual(mode.outcome, .finished)
            XCTAssertFalse(mode.wokeEarly)
            XCTAssertFalse(power.held)
        }
        XCTAssertEqual(power.events, ["hold", "sleep", "release", "hold", "sleep", "release"])
    }

    @MainActor func testQuickTestIsTenSecondsFromConfirmedSleep() async {
        let power = FakePower()
        let mode = DisplaySleep(power: power)
        mode.start(length: .quickTest)
        XCTAssertEqual(mode.length.limit, .seconds(10))
        mode.didWake()
        XCTAssertEqual(mode.phase, .requesting)
        mode.didSleep()
        mode.expired()
        XCTAssertEqual(mode.phase, .waking)
        mode.didWake()
        XCTAssertEqual(mode.outcome, .tested)
        XCTAssertFalse(mode.wokeEarly)
        XCTAssertEqual(power.events, ["hold", "sleep", "wake", "release"])
    }

    @MainActor func testEarlyWakeEndsSessionWithoutSendingScreensBackToSleep() async {
        let power = FakePower()
        let mode = DisplaySleep(power: power)
        mode.start(length: .timed(seconds: 600))
        mode.didSleep()
        mode.didWake()
        mode.expired()
        XCTAssertTrue(mode.wokeEarly)
        XCTAssertEqual(power.events, ["hold", "sleep", "release"])
        mode.reset()
        XCTAssertFalse(mode.wokeEarly)
    }

    @MainActor func testNoSleepIfSystemCannotStayAwake() async {
        let power = FakePower()
        let mode = DisplaySleep(power: power)
        power.allowHold = false
        mode.start(length: .quickTest)
        XCTAssertEqual(mode.outcome, .holdFailed)
        XCTAssertEqual(power.events, ["hold"])
        power.allowHold = true
        power.allowSleep = false
        mode.start(length: .quickTest)
        XCTAssertEqual(mode.outcome, .refused)
        XCTAssertFalse(power.held)
    }

    @MainActor func testUnconfirmedSleepOrWakeReleasesAssertion() async {
        let power = FakePower()
        let mode = DisplaySleep(power: power)
        mode.start(length: .quickTest)
        mode.expired()
        XCTAssertEqual(mode.outcome, .unconfirmed)
        XCTAssertFalse(power.held)
        mode.start(length: .quickTest)
        mode.didSleep()
        mode.expired()
        mode.expired()
        mode.didWake()
        XCTAssertEqual(mode.outcome, .wakeUnconfirmed)
        XCTAssertFalse(power.held)
    }

    @MainActor func testCancelDisarmsTimer() async throws {
        let power = FakePower()
        let mode = DisplaySleep(power: power)
        mode.start(length: .quickTest)
        mode.didSleep()
        mode.start(length: .quickTest)
        mode.cancel()
        mode.didWake()
        try await Task.sleep(for: .milliseconds(80))
        XCTAssertEqual(power.events, ["hold", "sleep", "wake", "release"])
        XCTAssertEqual(mode.outcome, .interrupted)
    }

    @MainActor func testCustomTimerRequestsWakeAndReleasesHold() async throws {
        let power = FakePower()
        let mode = DisplaySleep(power: power)
        mode.start(length: .timed(seconds: 1))
        mode.didSleep()
        try await Task.sleep(for: .milliseconds(1300))
        XCTAssertEqual(power.events, ["hold", "sleep", "wake"])
        mode.didWake()
        XCTAssertEqual(mode.outcome, .finished)
        XCTAssertFalse(mode.wokeEarly)
        XCTAssertFalse(power.held)
    }
}
