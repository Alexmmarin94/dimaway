import XCTest
@testable import DimAwayCore

private let wide = Display(id: 1, name: "Wide", key: "wide", portrait: false)
private let tall = Display(id: 2, name: "Tall", key: "tall", portrait: true)
private let original = Brightness.ddc(value: 42, maximum: 100)
private let table = Gamma(red: [0, 0.42, 1], green: [0, 0.5, 1], blue: [0, 0.51, 1])

@MainActor
private final class FakeDesktop: Desktop {
    var displays = [wide, tall]
    var brightness: [String: Brightness] = ["wide": original, "tall": .native(0.7)]
    var gamma = ["wide": table, "tall": table]
    var panels = Set<UInt32>()
    var overlays = Set<UInt32>()
    var protected = false
    var allowProtection = true
    var protectionMode: Blackout?
    var rejectedScreen: UInt32?
    var panelRequests = 0
    var allowOverlay = true
    var ignoreGamma = false
    var rejectRestore = false
    var ignoreMinimum = false
    var alternateReads = [UInt32]()
    var alternateWrites = [UInt32]()
    var reads = [UInt32]()
    var writes: [Brightness] = []
    var onRead: (() async -> Void)?
    var onWrite: (() async -> Void)?
    var onGamma: (() -> Void)?

    var missing: BrightnessProbe = .noReply
    func readBrightness(_ display: Display, alternate: Bool) async -> BrightnessProbe {
        if alternate { alternateReads.append(display.id) }
        reads.append(display.id)
        if let callback = onRead { onRead = nil; await callback() }
        return brightness[display.key!].map(BrightnessProbe.measured) ?? missing
    }
    func setBrightness(_ value: Brightness, on display: Display, alternate: Bool) async -> Brightness? {
        if alternate { alternateWrites.append(display.id) }
        writes.append(value)
        let isMinimum = value.matches(value.minimum)
        if !(isMinimum ? ignoreMinimum : rejectRestore) { brightness[display.key!] = value }
        if let callback = onWrite { onWrite = nil; await callback() }
        return brightness[display.key!]
    }

    func readGamma(_ display: Display) -> Gamma? { gamma[display.key!] }
    func setGamma(_ value: Gamma, on display: Display) -> Bool {
        onGamma?()
        if value.isBlack && display.id == rejectedScreen { return false }
        if !ignoreGamma { gamma[display.key!] = value }
        return true
    }
    func installBlackPanel(_ display: Display) -> Bool {
        panelRequests += 1
        panels.insert(display.id)
        overlays.insert(display.id)
        return allowOverlay
    }
    func beginProtection(for behavior: Blackout) -> Bool {
        protectionMode = behavior
        protected = allowProtection
        return protected
    }
    func endProtection() { protected = false; overlays.removeAll(); panels.removeAll() }
}

final class SessionTests: XCTestCase {
    private let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    override func tearDown() { try? FileManager.default.removeItem(at: file) }

    @MainActor func testLaunchAndInspectRespectSavedModesWithoutWriting() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.restore()
        await session.inspect(modes: ["wide": .overlay])
        XCTAssertEqual(mac.reads, [2])
        XCTAssertEqual(session.reports.map(\.original), [nil, .native(0.7)])
        XCTAssertTrue(mac.writes.isEmpty)
        XCTAssertFalse(mac.protected)
        XCTAssertEqual(session.phase, .idle)
    }

    @MainActor func testNoDisplaysAndOverlayOnly() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        mac.displays = []
        await session.start(modes: [:], length: .unlimited)
        XCTAssertEqual(session.problem, .noDisplays)
        mac.displays = [wide]
        await session.start(modes: ["wide": .overlay], length: .unlimited)
        XCTAssertEqual(mac.overlays, [1])
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        await session.restore()
        XCTAssertEqual(session.phase, .idle)
        XCTAssertTrue(mac.reads.isEmpty)
        XCTAssertTrue(mac.writes.isEmpty)
        XCTAssertTrue(mac.overlays.isEmpty)
    }

    @MainActor func testMixedMonitorsPersistBeforeBlackAndRestoreOnce() async throws {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        mac.onGamma = {
            let entries = try? Journal(url: self.file).load()
            XCTAssertEqual(entries?["wide"]?.brightness, original)
            XCTAssertEqual(entries?["tall"]?.gamma, table)
        }
        await session.start(modes: [:], length: .unlimited)
        XCTAssertTrue(mac.protected)
        XCTAssertEqual(mac.gamma["wide"], table.black)
        XCTAssertEqual(mac.brightness["wide"], original.minimum)
        XCTAssertEqual(mac.brightness["tall"], .native(0))
        XCTAssertEqual(session.reports.map(\.minimumVerified), [true, true])
        await session.start(modes: [:], length: .unlimited)
        XCTAssertEqual(mac.writes.count, 2)
        await session.restore()
        XCTAssertEqual(mac.brightness["wide"], original)
        XCTAssertEqual(mac.brightness["tall"], .native(0.7))
        XCTAssertEqual(mac.gamma["tall"], table)
        XCTAssertFalse(mac.protected)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    @MainActor func testFallbackForKVMAndIgnoredGamma() async {
        let mac = FakeDesktop()
        mac.brightness["wide"] = nil
        mac.ignoreGamma = true
        let session = Session(desktop: mac, file: file)
        await session.start(modes: ["tall": .visual], length: .unlimited)
        XCTAssertEqual(mac.overlays, [1, 2])
        XCTAssertTrue(mac.writes.isEmpty)
        await session.restore()
        XCTAssertTrue(mac.overlays.isEmpty)
        XCTAssertTrue(mac.writes.isEmpty)
    }

    @MainActor func testAutomaticMinimumIsIndependentOfBlockedSecondMonitor() async {
        let mac = FakeDesktop()
        mac.brightness["tall"] = nil
        let session = Session(desktop: mac, file: file)
        for failure in [BrightnessProbe.noRoute, .sendFailed, .readFailed, .noReply, .unsupported, .invalidReply, .timeout, .unavailable] {
            mac.missing = failure
            mac.writes = []
            await session.inspect()
            XCTAssertEqual(session.reports.map(\.probe), [.measured(original), failure])
            await session.start(modes: [:], length: .quickTest)
            XCTAssertEqual(session.reports.map(\.dimmed), [original.minimum, nil])
            XCTAssertEqual(mac.panels, [1, 2])
            await session.restore()
            XCTAssertEqual(session.reports.map(\.brightnessRestored), [true, nil])
            XCTAssertEqual(session.reports.last?.probe, failure)
            XCTAssertEqual(mac.writes, [original.minimum, original])
        }
    }

    @MainActor func testEveryDisplayReceivesClicksAndPanelsAreRemoved() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.start(modes: ["wide": .overlay], length: .quickTest)
        XCTAssertEqual(mac.panels, [1, 2])
        XCTAssertEqual(mac.overlays, [1, 2])
        await session.restore()
        XCTAssertTrue(mac.panels.isEmpty)
    }

    @MainActor func testIndependentOverrides() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.start(modes: ["tall": .overlay], length: .unlimited)
        XCTAssertEqual(mac.gamma["tall"], table)
        XCTAssertEqual(mac.overlays, [1, 2])
        XCTAssertEqual(mac.writes, [original.minimum])
        await session.restore()
        XCTAssertEqual(mac.writes.last, original)
    }

    @MainActor func testAmbiguousIdentitiesOnlyGetOverlays() async {
        let mac = FakeDesktop()
        mac.displays += [Display(id: 3, name: "Other", key: "wide", portrait: false),
                         Display(id: 4, name: "Unknown", key: nil, portrait: false)]
        let session = Session(desktop: mac, file: file)
        await session.start(modes: [:], length: .unlimited)
        XCTAssertEqual(mac.overlays, [1, 2, 3, 4])
        XCTAssertEqual(mac.writes, [.native(0)])
        await session.restore()
    }

    @MainActor func testNoFalseSuccessIfMonitorIgnoresWrite() async {
        let mac = FakeDesktop()
        mac.ignoreMinimum = true
        let session = Session(desktop: mac, file: file)
        await session.start(modes: [:], length: .unlimited)
        XCTAssertEqual(session.reports.map(\.minimumVerified), [false, false])
        XCTAssertEqual(session.reports.map(\.dimmed), [original, .native(0.7)])
        await session.restore()
        XCTAssertEqual(session.phase, .idle)
    }

    @MainActor func testInterruptedSessionPartialRecoveryAndRenumbering() async throws {
        let mac = FakeDesktop()
        await Session(desktop: mac, file: file).start(modes: [:], length: .unlimited)
        mac.displays = [tall]
        let restarted = Session(desktop: mac, file: file)
        await restarted.restore()
        XCTAssertEqual(restarted.phase, .pending)
        XCTAssertEqual(mac.brightness["tall"], .native(0.7))
        XCTAssertEqual(try Journal(url: file).load().count, 1)
        await restarted.start(modes: [:], length: .unlimited)
        XCTAssertEqual(mac.brightness["tall"], .native(0.7))
        mac.displays = [Display(id: 7, name: "Wide", key: "wide", portrait: false)]
        await restarted.restore()
        XCTAssertEqual(restarted.phase, .idle)
        XCTAssertEqual(mac.brightness["wide"], original)
        XCTAssertEqual(mac.gamma["wide"], table)
    }

    @MainActor func testFailedRestoreRetainsOnlyOutstandingValues() async throws {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.start(modes: [:], length: .unlimited)
        mac.rejectRestore = true
        await session.restore()
        let entries = try Journal(url: file).load()
        XCTAssertNil(entries["wide"]?.gamma)
        XCTAssertEqual(entries["wide"]?.brightness, original)
        XCTAssertEqual(session.problem, .recovery)
        XCTAssertFalse(mac.protected)
        mac.rejectRestore = false
        await session.restore()
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(mac.brightness["wide"], original)
    }

    @MainActor func testRecoveryDuringHardwareWriteCancelsFurtherDimming() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        mac.onWrite = {
            await session.restore()
            XCTAssertFalse(mac.protected)
            XCTAssertEqual(mac.gamma["wide"], table)
        }
        await session.start(modes: [:], length: .quickTest)
        XCTAssertFalse(mac.writes.contains(.native(0)))
        XCTAssertEqual(mac.brightness["wide"], original)
        XCTAssertEqual(session.phase, .idle)
    }

    @MainActor func testDamagedJournalBlocksChanges() async throws {
        let damaged = Data("invalid".utf8)
        try damaged.write(to: file)
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.start(modes: [:], length: .unlimited)
        XCTAssertEqual(session.problem, .storage)
        XCTAssertTrue(mac.writes.isEmpty)
        XCTAssertEqual(try Data(contentsOf: file), damaged)
    }

    @MainActor func testBackupWriteFailureLeavesDisplaysUntouched() async throws {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file.appendingPathComponent("session.json"))
        await session.inspect()
        // Simulate an unavailable storage directory after the initial scan.
        try Data().write(to: file)
        await session.start(modes: [:], length: .quickTest)
        XCTAssertEqual(session.problem, .storage)
        XCTAssertFalse(mac.protected)
        XCTAssertEqual(mac.gamma["wide"], table)
        XCTAssertTrue(mac.writes.isEmpty)
    }

    @MainActor func testAlreadyAtMinimumDoesNotWriteOrReplaceOriginal() async {
        let mac = FakeDesktop()
        mac.brightness["wide"] = original.minimum
        mac.brightness["tall"] = .ddc(value: 101, maximum: 100)
        let session = Session(desktop: mac, file: file)
        await session.start(modes: [:], length: .unlimited)
        XCTAssertEqual(session.reports.map(\.minimumVerified), [true, nil])
        await session.restore()
        XCTAssertTrue(mac.writes.isEmpty)
        XCTAssertEqual(mac.gamma["wide"], table)
    }

    @MainActor func testNoProtectionOrCoverageRollsBack() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        mac.allowProtection = false
        await session.start(modes: [:], length: .unlimited)
        XCTAssertEqual(session.problem, .protection)
        XCTAssertTrue(mac.writes.isEmpty)
        mac.allowProtection = true
        mac.allowOverlay = false
        await session.start(modes: ["tall": .overlay], length: .unlimited)
        XCTAssertEqual(session.problem, .coverage)
        XCTAssertEqual(mac.gamma["wide"], table)
        XCTAssertFalse(mac.protected)
        XCTAssertTrue(mac.overlays.isEmpty)
    }

    @MainActor func testAlternateHDMIIsPerMonitorAndSurvivesInterruptedRestore() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.inspect(modes: ["wide": .hdmi])
        XCTAssertEqual(mac.alternateReads, [1])
        XCTAssertTrue(mac.writes.isEmpty)
        await session.start(modes: ["wide": .hdmi], length: .unlimited)
        XCTAssertEqual(mac.alternateReads, [1, 1])
        XCTAssertEqual(mac.alternateWrites, [1])
        let recovered = Session(desktop: mac, file: file)
        await recovered.restore()
        XCTAssertEqual(mac.alternateWrites, [1, 1])
        XCTAssertEqual(mac.brightness["wide"], original)
        XCTAssertEqual(recovered.phase, .idle)
    }

    @MainActor func testFailedAlternateSendNeverWritesBlindly() async {
        let mac = FakeDesktop()
        mac.brightness["wide"] = nil
        mac.missing = .sendFailed
        let session = Session(desktop: mac, file: file)
        await session.start(modes: ["wide": .hdmi], length: .quickTest)
        XCTAssertEqual(session.reports.first?.probe, .sendFailed)
        XCTAssertEqual(mac.panels.count, 2)
        await session.restore()
        XCTAssertTrue(mac.alternateWrites.isEmpty)
        XCTAssertEqual(mac.writes, [.native(0), .native(0.7)])
    }

    @MainActor func testRemoteTrialUsesSameProtectionAndRestoresWithoutDDC() async {
        let mac = FakeDesktop()
        mac.brightness["wide"] = nil
        mac.missing = .readFailed
        let session = Session(desktop: mac, file: file)
        XCTAssertEqual(SessionLength.remoteTest.limit, .seconds(60))
        XCTAssertEqual(SessionLength.quickTest.limit, .seconds(10))
        XCTAssertNil(SessionLength.unlimited.limit)
        await session.start(modes: [:], length: .remoteTest)
        XCTAssertEqual(session.phase, .active)
        XCTAssertTrue(mac.protected)
        XCTAssertEqual(mac.panels, [1, 2])
        XCTAssertEqual(mac.writes, [.native(0)])
        await session.restore()
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(mac.writes, [.native(0), .native(0.7)])
        XCTAssertTrue(mac.panels.isEmpty)
        XCTAssertFalse(mac.protected)
        XCTAssertEqual(mac.gamma["wide"], table)
    }

    @MainActor func testColdStartCoversBothScreensBeforeDDCAndRepeatsWithoutModeChanges() async {
        let mac = FakeDesktop()
        mac.brightness["wide"] = nil
        mac.missing = .sendFailed
        mac.brightness["tall"] = .ddc(value: 59, maximum: 100)
        let session = Session(desktop: mac, file: file)
        await session.inspect()
        for length in [SessionLength.quickTest, .unlimited, .quickTest] {
            mac.onRead = {
                XCTAssertTrue(session.isCovered)
                XCTAssertEqual(mac.overlays, [1, 2])
                XCTAssertEqual(mac.writes, [])
            }
            await session.start(modes: [:], length: length)
            XCTAssertEqual(session.phase, .active)
            XCTAssertEqual(mac.overlays, [1, 2])
            XCTAssertEqual(session.reports.map(\.visual), [.gamma, .gamma])
            XCTAssertEqual(session.reports[0].probe, .sendFailed)
            XCTAssertEqual(mac.writes, [.ddc(value: 0, maximum: 100)])
            await session.restore()
            XCTAssertFalse(session.isCovered)
            XCTAssertTrue(mac.overlays.isEmpty)
            XCTAssertEqual(mac.writes.last, .ddc(value: 59, maximum: 100))
            XCTAssertEqual(session.reports[1].brightnessRestored, true)
            mac.writes = []
            mac.onRead = nil
        }
    }

    @MainActor func testWakeDuringFirstQueryRemovesBlackWithoutWritingOrLosingScan() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.inspect()
        mac.onRead = {
            XCTAssertTrue(session.isCovered)
            await session.restore()
            XCTAssertFalse(session.isCovered)
            XCTAssertTrue(mac.overlays.isEmpty)
        }
        await session.start(modes: [:], length: .quickTest)
        XCTAssertEqual(session.phase, .idle)
        XCTAssertTrue(mac.writes.isEmpty)
        XCTAssertEqual(session.reports.first?.original, original)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    @MainActor func testLayoutChangeDuringProbeRollsBackCoverage() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        mac.onRead = { mac.displays = [wide] }
        await session.start(modes: [:], length: .quickTest)
        XCTAssertEqual(session.problem, .changed)
        XCTAssertFalse(mac.protected)
        XCTAssertTrue(mac.overlays.isEmpty)
        XCTAssertTrue(mac.writes.isEmpty)
    }

    @MainActor func testTenSecondTrialRestoresAutomatically() async throws {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.start(modes: [:], length: .quickTest)
        try await Task.sleep(for: .seconds(9))
        XCTAssertEqual(mac.overlays, [1, 2])
        XCTAssertEqual(session.phase, .active)
        try await Task.sleep(for: .seconds(2))
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(mac.brightness["wide"], original)
        XCTAssertFalse(mac.protected)
    }

    @MainActor func testChangingOneMethodOnlyChecksThatScreenAndIgnoresStaleResults() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.inspect()
        mac.reads = []
        mac.onRead = {
            XCTAssertTrue(session.reports[0].checking)
            XCTAssertEqual(session.phase, .idle)
            XCTAssertFalse(session.reports[1].checking)
            XCTAssertEqual(session.reports[1].original, .native(0.7))
            session.refresh(modes: ["wide": .automatic], only: wide.id)
            session.refresh(modes: ["wide": .overlay], only: wide.id)
            XCTAssertFalse(session.reports[0].checking)
        }
        session.refresh(modes: ["wide": .hdmi], only: wide.id)
        XCTAssertTrue(session.reports[0].checking)
        await session.waitForChecks()
        XCTAssertEqual(mac.reads, [wide.id])
        XCTAssertEqual(mac.alternateReads, [wide.id])
        XCTAssertNil(session.reports[0].probe)
        XCTAssertEqual(session.reports[1].original, .native(0.7))
    }

    @MainActor func testStartWhileInspectingCoversImmediatelyAndUsesNewMethod() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        var activation: Task<Void, Never>?
        mac.onRead = {
            activation = Task { await session.start(modes: ["wide": .overlay], length: .unlimited) }
            for _ in 0..<100 where !session.isCovered { await Task.yield() }
            XCTAssertEqual(mac.overlays, [1, 2])
        }
        await session.inspect()
        await activation?.value
        XCTAssertEqual(session.phase, .active)
        XCTAssertEqual(mac.reads, [1, 2])
        XCTAssertNil(session.reports[0].probe)
        XCTAssertEqual(mac.writes, [.native(0)])
        await session.restore()
    }

    @MainActor func testConfigurableSessionRestoresWithoutQuickTest() async throws {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.start(modes: [:], length: .timed(seconds: 1))
        XCTAssertTrue(session.isCovered)
        try await Task.sleep(for: .milliseconds(1300))
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(mac.brightness["wide"], original)
        XCTAssertFalse(session.isCovered)
    }

    @MainActor func testAgentUsesOutputOnlyOnBothScreensEvenWhenDDCSendFails() async {
        let mac = FakeDesktop()
        mac.allowOverlay = false
        mac.brightness["wide"] = nil
        mac.missing = .sendFailed
        mac.brightness["tall"] = .ddc(value: 59, maximum: 100)
        let session = Session(desktop: mac, file: file)
        mac.onRead = {
            XCTAssertTrue(mac.gamma.values.allSatisfy(\.isBlack))
            XCTAssertTrue(FileManager.default.fileExists(atPath: self.file.path))
        }
        await session.start(modes: [:], length: .unlimited, behavior: .agent)
        XCTAssertEqual(session.phase, .active)
        XCTAssertEqual(mac.protectionMode, .agent)
        XCTAssertEqual(mac.panelRequests, 0)
        XCTAssertFalse(session.isCovered)
        XCTAssertEqual(session.reports.map(\.output), [.verified, .verified])
        XCTAssertEqual(session.reports[0].probe, .sendFailed)
        XCTAssertEqual(mac.writes, [.ddc(value: 0, maximum: 100)])
        await session.restore()
        XCTAssertEqual(mac.writes.last, .ddc(value: 59, maximum: 100))
        XCTAssertEqual(mac.gamma, ["wide": table, "tall": table])
        XCTAssertFalse(mac.protected)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
        mac.allowOverlay = true
        await session.start(modes: [:], length: .unlimited)
        XCTAssertEqual(mac.protectionMode, .remote)
        XCTAssertEqual(mac.panelRequests, 2)
        await session.restore()
    }

    @MainActor func testAgentRequiresExitAndSafeOriginalsBeforeChangingAnyDisplay() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        mac.allowProtection = false
        await session.start(modes: [:], length: .unlimited, behavior: .agent)
        XCTAssertEqual(session.problem, .agentProtection)
        mac.allowProtection = true
        mac.onGamma = { XCTFail("No writes without a complete original set") }
        mac.gamma["tall"] = nil
        await session.start(modes: [:], length: .quickTest, behavior: .agent)
        XCTAssertEqual(session.problem, .agentOutput)
        XCTAssertEqual(session.reports[1].output, .unavailable)
        mac.displays = [wide, Display(id: 3, name: "Duplicate", key: "wide", portrait: false)]
        await session.start(modes: [:], length: .unlimited, behavior: .agent)
        XCTAssertEqual(session.reports.map(\.output), [.unavailable, .unavailable])
        XCTAssertEqual(session.phase, .idle)
        XCTAssertFalse(mac.protected)
        XCTAssertEqual(mac.panelRequests, 0)
        XCTAssertTrue(mac.writes.isEmpty)
    }

    @MainActor func testAgentRollsBackRejectedOrIgnoredGammaOnSecondScreen() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        mac.rejectedScreen = tall.id
        await session.start(modes: [:], length: .quickTest, behavior: .agent)
        XCTAssertEqual(session.problem, .agentOutput)
        XCTAssertEqual(session.reports[1].output, .rejected)
        XCTAssertEqual(mac.gamma["wide"], table)
        XCTAssertTrue(mac.reads.isEmpty)
        mac.ignoreGamma = true
        await session.start(modes: [:], length: .unlimited, behavior: .agent)
        XCTAssertEqual(session.reports[0].output, .rejected)
        XCTAssertEqual(session.phase, .idle)
        XCTAssertFalse(mac.protected)
        XCTAssertEqual(mac.panelRequests, 0)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    @MainActor func testAgentEmergencyRestoreDuringProbeDoesNotWriteBrightness() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        mac.onRead = {
            await session.restore()
            XCTAssertEqual(mac.gamma, ["wide": table, "tall": table])
            XCTAssertFalse(mac.protected)
        }
        await session.start(modes: [:], length: .unlimited, behavior: .agent)
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(mac.panelRequests, 0)
        XCTAssertTrue(mac.writes.isEmpty)
    }

    @MainActor func testAgentRestoreDuringAlternateWriteAndRetryAfterFailure() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        mac.rejectRestore = true
        mac.onWrite = {
            await session.restore()
            XCTAssertEqual(mac.gamma, ["wide": table, "tall": table])
        }
        await session.start(modes: ["wide": .hdmi], length: .unlimited, behavior: .agent)
        XCTAssertEqual(session.phase, .pending)
        XCTAssertEqual(mac.alternateWrites, [1, 1])
        mac.rejectRestore = false
        let recovered = Session(desktop: mac, file: file)
        await recovered.restore()
        XCTAssertEqual(recovered.phase, .idle)
        XCTAssertEqual(mac.alternateWrites, [1, 1, 1])
        XCTAssertEqual(mac.brightness["wide"], original)
    }

    @MainActor func testAgentStopsIfColorProfileChangesDuringUse() async throws {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.start(modes: ["wide": .overlay, "tall": .visual], length: .unlimited, behavior: .agent)
        XCTAssertTrue(mac.reads.isEmpty)
        XCTAssertTrue(mac.gamma.values.allSatisfy(\.isBlack))
        mac.gamma["tall"] = table
        try await Task.sleep(for: .milliseconds(2600))
        XCTAssertEqual(session.problem, .agentOutput)
        XCTAssertEqual(session.reports[1].output, .lost)
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(mac.gamma["wide"], table)
        XCTAssertEqual(mac.panelRequests, 0)
    }

    @MainActor func testAgentQuickTestTimesOutWithoutAnyInput() async throws {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        await session.start(modes: [:], length: .quickTest, behavior: .agent)
        try await Task.sleep(for: .seconds(9))
        XCTAssertEqual(session.phase, .active)
        XCTAssertTrue(mac.gamma.values.allSatisfy(\.isBlack))
        try await Task.sleep(for: .seconds(2))
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(mac.gamma, ["wide": table, "tall": table])
        XCTAssertEqual(mac.brightness["wide"], original)
        XCTAssertFalse(mac.protected)
    }

    @MainActor func testAgentRequiresJournalBeforeOutputChange() async throws {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file.appendingPathComponent("session.json"))
        await session.inspect()
        try Data().write(to: file)
        mac.onGamma = { XCTFail("Should not write color without a journal") }
        await session.start(modes: [:], length: .quickTest, behavior: .agent)
        XCTAssertEqual(session.problem, .storage)
        XCTAssertEqual(session.phase, .idle)
        XCTAssertTrue(mac.writes.isEmpty)
        XCTAssertFalse(mac.protected)
    }

    @MainActor func testAgentDisconnectDuringReadKeepsRemovedDisplayBackup() async {
        let mac = FakeDesktop()
        let session = Session(desktop: mac, file: file)
        mac.onRead = { mac.displays = [wide] }
        await session.start(modes: [:], length: .unlimited, behavior: .agent)
        XCTAssertEqual(session.phase, .pending)
        XCTAssertEqual(mac.gamma["wide"], table)
        XCTAssertTrue(mac.writes.isEmpty)
        XCTAssertFalse(mac.protected)
        XCTAssertNil(session.agentStart)
        mac.displays = [wide, tall]
        await session.restore()
        XCTAssertEqual(session.phase, .idle)
        XCTAssertEqual(mac.gamma["tall"], table)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }
}
