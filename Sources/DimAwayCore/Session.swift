import Foundation

@MainActor
public protocol Desktop: AnyObject {
    var displays: [Display] { get }
    func readBrightness(_ display: Display, alternate: Bool) async -> BrightnessProbe
    /// Return the actual reading after writing. A successful send is insufficient.
    func setBrightness(_ value: Brightness, on display: Display, alternate: Bool) async -> Brightness?
    func readGamma(_ display: Display) -> Gamma?
    func setGamma(_ table: Gamma, on display: Display) -> Bool
    func installBlackPanel(_ display: Display) -> Bool
    func beginProtection() -> Bool
    func endProtection()
}

public enum SessionLength: Equatable {
    case quickTest, remoteTest, unlimited, timed(seconds: Int)

    public var limit: Duration? {
        switch self {
        case .quickTest: return .seconds(10)
        case .remoteTest: return .seconds(60)
        case .timed(let seconds): return .seconds(max(1, seconds))
        case .unlimited: return nil
        }
    }
}

public enum Mode: String, Codable, CaseIterable {
    case automatic, hdmi, visual, overlay
    var controlsBrightness: Bool { self == .automatic || self == .hdmi }
}
public enum Visual { case gamma, overlay }
public enum Phase { case idle, starting, active, restoring, pending }
public enum Problem { case storage, noDisplays, protection, coverage, recovery, changed }

public struct Report {
    public let display: Display
    public var checking = false
    public var probe: BrightnessProbe?
    public var original: Brightness? { probe?.value }
    public var dimmed: Brightness?
    public var visual: Visual?
    public var minimumVerified: Bool?
    public var brightnessRestored: Bool?
    public var gammaRestored: Bool?
}

/// Serializes transitions on the main actor. Only the hardware worker suspends.
/// A restore request can arrive while a DDC transaction is in flight.
@MainActor
public final class Session {
    private let desktop: Desktop
    private let journal: Journal
    private var cancelled = false
    private var protected = false
    private var timer: Task<Void, Never>?
    private var backups = [String: Backup]()
    private var loaded = false

    public var isCovered: Bool { protected && !cancelled }
    public private(set) var phase: Phase = .idle { didSet { changed?() } }
    public private(set) var reports: [Report] = []
    public private(set) var problem: Problem?
    public var changed: (() -> Void)?

    public init(desktop: Desktop, file: URL) {
        self.desktop = desktop
        journal = Journal(url: file)
    }

    private func load() -> Bool {
        guard !loaded else { return true }
        do {
            backups = try journal.load()
            loaded = true
            return true
        } catch {
            problem = .storage
            phase = .pending
            return false
        }
    }

    private func uniqueKey(_ display: Display, among displays: [Display]) -> String? {
        guard let key = display.key, !key.isEmpty,
              displays.filter({ $0.key == key }).count == 1 else { return nil }
        return key
    }

    // Scanning is independent of the session phase. Keep reads serial, coalesce
    // pending changes per display, and discard results from superseded requests.
    private struct Check {
        let id = UUID()
        let display: Display
        let alternate: Bool
    }
    private var queue: [Check] = []
    private var worker: Task<Void, Never>?
    public var scanChanged: (() -> Void)?

    public func refresh(modes: [String: Mode], only displayID: UInt32? = nil) {
        guard phase == .idle, load(), backups.isEmpty else { return }
        let screens = desktop.displays
        problem = screens.isEmpty ? .noDisplays : nil
        let full = displayID == nil || screens != reports.map(\.display)
        if full {
            queue.removeAll()
            reports = screens.map { Report(display: $0) }
        }
        for (index, screen) in screens.enumerated() where full || screen.id == displayID {
            queue.removeAll { $0.display.id == screen.id }
            var report = Report(display: screen)
            if let key = uniqueKey(screen, among: screens) {
                let mode = modes[key] ?? .automatic
                if mode.controlsBrightness {
                    report.checking = true
                    queue.append(Check(display: screen, alternate: mode == .hdmi))
                }
            } else {
                report.probe = .noRoute
            }
            reports[index] = report
        }
        if worker == nil, !queue.isEmpty {
            worker = Task { [weak self] in await self?.drainChecks() }
        }
        scanChanged?()
    }

    private func drainChecks() async {
        defer { worker = nil }
        while let check = queue.first {
            let probe = await desktop.readBrightness(check.display, alternate: check.alternate)
            guard queue.first?.id == check.id else { continue }
            queue.removeFirst()
            if let index = reports.firstIndex(where: { $0.display == check.display }) {
                reports[index].checking = false
                reports[index].probe = probe
                scanChanged?()
            }
        }
    }

    public func inspect(modes: [String: Mode] = [:]) async {
        guard phase == .idle, load() else { return }
        guard backups.isEmpty else { await restore(); return }
        refresh(modes: modes)
        await waitForChecks()
    }

    func waitForChecks() async { await worker?.value }

    public func interruptChecks() {
        queue.removeAll()
    }

    public func resumeChecks(modes: [String: Mode]) {
        for report in reports where report.checking {
            refresh(modes: modes, only: report.display.id)
        }
    }

    public func start(modes: [String: Mode], length: SessionLength) async {
        guard phase == .idle, load() else { return }
        guard backups.isEmpty else { await restore(); return }
        problem = nil
        cancelled = false
        interruptChecks()
        phase = .starting
        let screens = desktop.displays
        guard !screens.isEmpty else { problem = .noDisplays; phase = .idle; return }
        guard desktop.beginProtection() else { problem = .protection; phase = .idle; return }
        protected = true

        // Cover every screen before the first potentially slow monitor query.
        // Reading back a zero gamma table cannot prove the desktop is black.
        for screen in screens {
            guard desktop.installBlackPanel(screen) else {
                release()
                problem = .coverage
                phase = .idle
                return
            }
        }
        // Keep the previous scan available if cancelled during the first read.
        var next = screens.map { Report(display: $0, visual: .overlay) }
        if let limit = length.limit {
            let deadline = ContinuousClock.now.advanced(by: limit)
            timer = Task { [weak self] in
                do { try await Task.sleep(until: deadline, clock: .continuous) } catch { return }
                guard !Task.isCancelled else { return }
                await self?.restore()
            }
        }
        // An in-flight read can finish under the panels. Never race it with
        // a fresh hardware operation or let it postpone the visible blackout.
        if let worker {
            await worker.value
            if cancelled { phase = .idle; return }
        }
        var snapshot = [String: Backup]()
        for (i, screen) in screens.enumerated() {
            guard let key = uniqueKey(screen, among: screens) else {
                next[i].probe = .noRoute
                continue
            }
            var item = Backup()
            let mode = modes[key] ?? .automatic
            if mode.controlsBrightness {
                let probe = await desktop.readBrightness(screen, alternate: mode == .hdmi)
                next[i].probe = probe
                if let value = probe.value {
                    if value.matches(value.minimum) {
                        next[i].minimumVerified = true
                        next[i].dimmed = value
                    } else {
                        item.brightness = value
                        if mode == .hdmi { item.alternate = true }
                    }
                }
            }
            if cancelled { phase = .idle; return }
            if mode != .overlay, let gamma = desktop.readGamma(screen), gamma.valid, !gamma.isBlack {
                item.gamma = gamma
            }
            if !item.empty { snapshot[key] = item }
        }
        guard desktop.displays == screens else {
            release()
            problem = .changed
            phase = .idle
            return
        }
        reports = next
        do {
            if !snapshot.isEmpty { try journal.save(snapshot) }
            backups = snapshot
        } catch {
            release()
            problem = .storage
            phase = .idle
            return
        }

        // Gamma is an additional physical-output safeguard. Never make
        // the black panels transparent, even when the LUT reads back as zero.
        for (i, screen) in screens.enumerated() {
            if let key = screen.key, let gamma = backups[key]?.gamma,
               desktop.setGamma(gamma.black, on: screen), desktop.readGamma(screen)?.isBlack == true {
                reports[i].visual = .gamma
            }
        }
        for (i, screen) in screens.enumerated() {
            guard !cancelled else { break }
            guard let key = screen.key, let original = backups[key]?.brightness else { continue }
            let actual = await desktop.setBrightness(original.minimum, on: screen, alternate: backups[key]?.alternate == true)
            reports[i].dimmed = actual
            reports[i].minimumVerified = original.minimum.matches(actual)
        }
        if cancelled { await finish() }
        else { phase = .active }
    }

    public func restore() async {
        switch phase {
        case .starting:
            cancelled = true
            // Uncover immediately even if a hardware call is still waiting.
            restoreVisuals()
        case .active:
            await finish()
        case .idle, .pending:
            guard load() else { return }
            problem = nil
            await finish()
        case .restoring:
            break
        }
    }

    private func release() {
        timer?.cancel()
        timer = nil
        if protected { desktop.endProtection(); protected = false }
    }

    private func restoreVisuals() {
        let screens = desktop.displays
        for screen in screens {
            guard let key = uniqueKey(screen, among: screens), let gamma = backups[key]?.gamma else { continue }
            let success = gamma.matches(desktop.readGamma(screen)) ||
                (desktop.setGamma(gamma, on: screen) && gamma.matches(desktop.readGamma(screen)))
            if success { backups[key]?.gamma = nil }
            if let index = reports.firstIndex(where: { $0.display.key == key }) {
                reports[index].gammaRestored = success
            }
        }
        release()
    }

    private func finish() async {
        phase = .restoring
        restoreVisuals()
        // Checkpoint color recovery before another potentially slow bus call.
        // An interrupted second attempt should not overwrite a new color profile.
        backups = backups.filter { !$0.value.empty }
        if !backups.isEmpty { try? journal.save(backups) }
        let screens = desktop.displays
        for screen in screens {
            guard let key = uniqueKey(screen, among: screens),
                  let value = backups[key]?.brightness else { continue }
            let success = value.matches(await desktop.setBrightness(value, on: screen, alternate: backups[key]?.alternate == true))
            if success { backups[key]?.brightness = nil }
            if let index = reports.firstIndex(where: { $0.display.key == key }) {
                reports[index].brightnessRestored = success
            }
        }
        backups = backups.filter { !$0.value.empty }
        do {
            try journal.save(backups)
            if !backups.isEmpty { problem = .recovery }
            phase = backups.isEmpty ? .idle : .pending
        } catch {
            problem = .storage
            phase = .pending
        }
    }
}
