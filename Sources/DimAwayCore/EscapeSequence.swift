/// The global hotkey handler supplies only releases of unmodified Escape.
/// Holding the key (auto-repeated key downs) cannot complete the sequence.
public struct EscapeSequence {
    public static let count = 5
    public static let seconds = 3
    private var releases: [Double] = []

    public init() {}

    public mutating func release(at time: Double) -> Bool {
        guard time.isFinite else { return false }
        if let last = releases.last, time <= last { return false }
        releases.removeAll { time - $0 > Double(Self.seconds) }
        releases.append(time)
        guard releases.count == Self.count else { return false }
        releases.removeAll()
        return true
    }
}
