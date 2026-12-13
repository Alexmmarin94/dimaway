import Foundation

@MainActor
public protocol Desktop: AnyObject {
    var displays: [Display] { get }
    func readBrightness(_ display: Display, alternate: Bool) async -> BrightnessProbe
    /// Return the actual reading after writing. A successful send is insufficient.
    func setBrightness(_ value: Brightness, on display: Display, alternate: Bool) async -> Brightness?
    func readGamma(_ display: Display) -> Gamma?
    func setGamma(_ table: Gamma, on display: Display) -> Bool
    func installPanel(_ display: Display, black: Bool) -> Bool
    func beginProtection() -> Bool
    func endProtection()
}

public enum SessionLength {
    case quickTest, remoteTest, unlimited

    public var limit: Duration? {
        switch self {
        case .quickTest: return .seconds(10)
        case .remoteTest: return .seconds(60)
        case .unlimited: return nil
        }
    }
}

public enum Mode: String, Codable, CaseIterable {
    case automatic, hdmi, visual, overlay
    var controlsBrightness: Bool { self == .automatic || self == .hdmi }
}
public enum Visual { case gamma, overlay }
public enum Phase { case idle, inspecting, starting, active, restoring, pending }
public enum Problem { case storage, noDisplays, protection, coverage, recovery, changed }

public struct Report {
    public let display: Display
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

    public func inspect(modes: [String: Mode] = [:]) async {
        guard phase == .idle, load() else { return }
        guard backups.isEmpty else { await restore(); return }
        phase = .inspecting
        let screens = desktop.displays
        problem = screens.isEmpty ? .noDisplays : nil
        reports = []
        for screen in screens {
            var report = Report(display: screen)
            if let key = uniqueKey(screen, among: screens) {
                let mode = modes[key] ?? .automatic
                if mode.controlsBrightness {
                    report.probe = await desktop.readBrightness(screen, alternate: mode == .hdmi)
                }
            } else {
                report.probe = .noRoute
            }
            reports.append(report)
        }
        phase = .idle
    }

    public func start(modes: [String: Mode], length: SessionLength) async {
        guard phase == .idle, load() else { return }
        guard backups.isEmpty else { await restore(); return }
        problem = nil
        cancelled = false
        phase = .starting
        let screens = desktop.displays
        guard !screens.isEmpty else { problem = .noDisplays; phase = .idle; return }
        reports = screens.map { Report(display: $0) }
        var snapshot = [String: Backup]()
        for (i, screen) in screens.enumerated() {
            guard let key = uniqueKey(screen, among: screens) else {
                reports[i].probe = .noRoute
                continue
            }
            var item = Backup()
            let mode = modes[key] ?? .automatic
            if mode.controlsBrightness {
                let probe = await desktop.readBrightness(screen, alternate: mode == .hdmi)
                reports[i].probe = probe
                if let value = probe.value {
                    if value.matches(value.minimum) {
                        reports[i].minimumVerified = true
                        reports[i].dimmed = value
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
        guard desktop.displays == screens else { problem = .changed; phase = .idle; return }
        guard desktop.beginProtection() else { problem = .protection; phase = .idle; return }
        protected = true
        do {
            if !snapshot.isEmpty { try journal.save(snapshot) }
            backups = snapshot
        } catch {
            release()
            problem = .storage
            phase = .idle
            return
        }

        // Start the deadline before the first black frame, including hardware latency.
        if let limit = length.limit {
            timer = Task { [weak self] in
                do { try await Task.sleep(for: limit) } catch { return }
                await self?.restore()
            }
        }
        for (i, screen) in screens.enumerated() {
            if let key = screen.key, let gamma = backups[key]?.gamma,
               desktop.setGamma(gamma.black, on: screen), desktop.readGamma(screen)?.isBlack == true {
                reports[i].visual = .gamma
            } else {
                reports[i].visual = .overlay
            }
            // Every screen must receive double clicks, even with working gamma.
            guard desktop.installPanel(screen, black: reports[i].visual == .overlay) else {
                problem = .coverage
                await finish()
                return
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
        case .inspecting, .restoring:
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
