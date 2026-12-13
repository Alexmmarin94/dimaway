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
    @MainActor func testTrialNeedsBothNotificationsBeforeExtendedUse() async {
        let power = FakePower()
        let mode = DisplaySleep(power: power)
        mode.start(trial: false)
        XCTAssertTrue(power.events.isEmpty)
        mode.start(trial: true)
        mode.didWake()
        XCTAssertFalse(mode.tested)
        mode.didSleep()
        XCTAssertEqual(mode.phase, .sleeping)
        mode.expired()
        XCTAssertEqual(mode.phase, .waking)
        XCTAssertTrue(power.held)
        XCTAssertFalse(mode.tested)
        mode.didWake()
        XCTAssertTrue(mode.tested)
        XCTAssertEqual(power.events, ["hold", "sleep", "wake", "release"])
        mode.start(trial: false)
        mode.didSleep()
        mode.expired()
        XCTAssertTrue(power.held)
        mode.didWake()
        XCTAssertEqual(mode.outcome, .finished)
        XCTAssertFalse(power.held)
        XCTAssertFalse(mode.tested)
    }

    @MainActor func testNoSleepIfSystemCannotStayAwake() async {
        let power = FakePower()
        let mode = DisplaySleep(power: power)
        power.allowHold = false
        mode.start(trial: true)
        XCTAssertEqual(mode.outcome, .holdFailed)
        XCTAssertEqual(power.events, ["hold"])
        power.allowHold = true
        power.allowSleep = false
        mode.start(trial: true)
        XCTAssertEqual(mode.outcome, .refused)
        XCTAssertFalse(power.held)
    }

    @MainActor func testUnconfirmedSleepOrWakeNeverUnlocks() async {
        let power = FakePower()
        let mode = DisplaySleep(power: power)
        mode.start(trial: true)
        mode.expired()
        XCTAssertEqual(mode.outcome, .unconfirmed)
        XCTAssertFalse(power.held)
        mode.start(trial: true)
        mode.didSleep()
        mode.expired()
        mode.expired()
        mode.didWake()
        XCTAssertEqual(mode.outcome, .wakeUnconfirmed)
        XCTAssertFalse(mode.tested)
        XCTAssertFalse(power.held)
    }

    @MainActor func testCancelDisarmsTimerAndInvalidatesTest() async throws {
        let power = FakePower()
        let mode = DisplaySleep(power: power, trialDuration: .milliseconds(20))
        mode.start(trial: true)
        mode.didSleep()
        mode.start(trial: true)
        mode.cancel()
        mode.didWake()
        try await Task.sleep(for: .milliseconds(80))
        XCTAssertEqual(power.events, ["hold", "sleep", "wake", "release"])
        XCTAssertEqual(mode.outcome, .interrupted)
        XCTAssertFalse(mode.tested)
    }

    @MainActor func testTimedWakeIsRequestedOnlyInTrial() async throws {
        let power = FakePower()
        let mode = DisplaySleep(power: power, trialDuration: .milliseconds(25))
        mode.start(trial: true)
        mode.didSleep()
        try await Task.sleep(for: .milliseconds(150))
        XCTAssertEqual(power.events, ["hold", "sleep", "wake"])
        mode.didWake()
        XCTAssertEqual(mode.outcome, .tested)
        mode.reset()
        XCTAssertFalse(mode.tested)
    }
}
