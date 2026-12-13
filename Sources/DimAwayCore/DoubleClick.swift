import Foundation

/// One detector per panel. Some remote clients send two independent clicks,
/// so use the Mac's double-click interval and nearby release positions.
public struct DoubleClick {
    private var first: (time: TimeInterval, x: Double, y: Double)?

    public init() {}

    public mutating func release(at time: TimeInterval, x: Double, y: Double, interval: TimeInterval) -> Bool {
        if let first, time > first.time, time - first.time <= interval,
           hypot(x - first.x, y - first.y) <= 6 {
            self.first = nil
            return true
        }
        first = (time, x, y)
        return false
    }
}
