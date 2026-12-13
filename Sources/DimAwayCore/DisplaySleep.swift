import Foundation

/// Local, opt-in display sleep. Never issues DDC commands or installs overlays.
/// A successful request alone does not establish that the screens slept.
@MainActor
public protocol DisplayPower: AnyObject {
    func holdSystemAwake() -> Bool
    func requestDisplaySleep() -> Bool
    func requestWake()
    func releaseSystem()
}

@MainActor
public final class DisplaySleep {
    public enum Phase { case idle, requesting, sleeping, waking }
    public enum Outcome { case tested, finished, holdFailed, refused, unconfirmed, wakeUnconfirmed, interrupted }
    public private(set) var phase: Phase = .idle
    public private(set) var outcome: Outcome?
    public private(set) var tested = false
    public private(set) var isTrial = false
    public var busy: Bool { phase != .idle }
    public var changed: (() -> Void)?

    private let power: DisplayPower
    private var timer: Task<Void, Never>?
    private var held = false
    private let trialDuration: Duration

    public convenience init(power: DisplayPower) {
        self.init(power: power, trialDuration: .seconds(20))
    }

    init(power: DisplayPower, trialDuration: Duration) {
        self.power = power
        self.trialDuration = trialDuration
    }

    public func reset() {
        guard !busy else { return }
        tested = false
        outcome = nil
        changed?()
    }

    public func start(trial: Bool) {
        guard !busy, trial || tested else { return }
        outcome = nil
        isTrial = trial
        tested = false
        guard power.holdSystemAwake() else { finish(.holdFailed); return }
        held = true
        phase = .requesting
        arm(.seconds(6))
        guard power.requestDisplaySleep() else { finish(.refused); return }
        changed?()
    }

    public func didSleep() {
        guard phase == .requesting else { return }
        phase = .sleeping
        timer?.cancel()
        if isTrial { arm(trialDuration) }
        changed?()
    }

    public func didWake() {
        guard phase == .sleeping || phase == .waking else { return }
        finish(isTrial ? .tested : .finished)
    }

    /// Reopen, quit or a topology change must never count as a successful test.
    public func cancel() {
        guard busy else { return }
        power.requestWake()
        finish(.interrupted)
    }

    private func arm(_ duration: Duration) {
        timer?.cancel()
        timer = Task { [weak self] in
            do { try await Task.sleep(for: duration) } catch { return }
            guard !Task.isCancelled else { return }
            self?.expired()
        }
    }

    func expired() {
        switch phase {
        case .requesting:
            power.requestWake()
            finish(.unconfirmed)
        case .sleeping:
            guard isTrial else { return }
            phase = .waking
            arm(.seconds(6))
            power.requestWake()
            changed?()
        case .waking:
            power.requestWake()
            finish(.wakeUnconfirmed)
        case .idle: break
        }
    }

    private func finish(_ result: Outcome) {
        timer?.cancel()
        timer = nil
        phase = .idle
        if held { power.releaseSystem(); held = false }
        tested = result == .tested
        outcome = result
        changed?()
    }
}
