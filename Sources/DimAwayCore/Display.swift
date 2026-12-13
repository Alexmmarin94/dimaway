import Foundation

public struct Display: Equatable, Identifiable {
    public let id: UInt32
    public let name: String
    public let key: String?
    public let portrait: Bool

    public init(id: UInt32, name: String, key: String?, portrait: Bool) {
        self.id = id
        self.name = name
        self.key = key
        self.portrait = portrait
    }
}

public enum BrightnessProbe: Codable, Equatable {
    case measured(Brightness)
    case noRoute, sendFailed, readFailed, noReply, timeout, unsupported, invalidReply, unavailable

    public var value: Brightness? {
        guard case .measured(let level) = self, level.valid else { return nil }
        return level
    }
}

public enum Brightness: Codable, Equatable {
    case native(Float)
    case ddc(value: UInt16, maximum: UInt16)

    public var valid: Bool {
        switch self {
        case .native(let value): return (0...1).contains(value)
        case .ddc(let value, let maximum): return maximum > 0 && value <= maximum
        }
    }

    public var minimum: Self {
        switch self {
        case .native: return .native(0)
        case .ddc(_, let maximum): return .ddc(value: 0, maximum: maximum)
        }
    }

    public func matches(_ other: Self?) -> Bool {
        guard let other, valid, other.valid else { return false }
        if case .native(let a) = self, case .native(let b) = other {
            return abs(a - b) < 0.001
        }
        return self == other
    }
}

public struct Gamma: Codable, Equatable {
    public let red: [Float]
    public let green: [Float]
    public let blue: [Float]

    public init(red: [Float], green: [Float], blue: [Float]) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    public var valid: Bool {
        (2...65536).contains(red.count) && red.count == green.count && green.count == blue.count
            && [red, green, blue].allSatisfy { $0.allSatisfy { (0...1).contains($0) } }
    }

    public var isBlack: Bool {
        valid && [red, green, blue].allSatisfy { $0.allSatisfy { $0 == 0 } }
    }

    public var black: Gamma {
        let zeros = [Float](repeating: 0, count: red.count)
        return Gamma(red: zeros, green: zeros, blue: zeros)
    }

    public func matches(_ other: Gamma?) -> Bool {
        guard let other, other.valid, valid, isBlack == other.isBlack, red.count == other.red.count else { return false }
        // Some GPUs quantize the table on write.
        return zip([red, green, blue], [other.red, other.green, other.blue]).allSatisfy {
            zip($0, $1).allSatisfy { abs($0 - $1) <= 1.0 / 255 }
        }
    }
}

/// MCCS luminance only. Based on waydabber/m1ddc, see THIRD_PARTY_NOTICES.md.
public enum Luminance {
    private static func packet(_ bytes: [UInt8]) -> [UInt8] {
        bytes + [bytes.reduce(0x6E ^ 0x51, ^)]
    }

    public static let query = packet([0x82, 0x01, 0x10])

    public static func set(_ value: UInt16) -> [UInt8] {
        packet([0x84, 0x03, 0x10, UInt8(value >> 8), UInt8(truncatingIfNeeded: value)])
    }

    public static func decode(_ reply: [UInt8]) -> Brightness? {
        probe(reply).value
    }

    public static func probe(_ reply: [UInt8]) -> BrightnessProbe {
        if reply.allSatisfy({ $0 == 0 }) { return .noReply }
        guard reply.count >= 11, reply[0] == 0x6E, reply[1] == 0x88 || reply[1] == 0x51,
              reply[2] == 0x02, reply[4] == 0x10,
              reply[2...9].reduce(0x50 ^ 0x6E ^ 0x88, ^) == reply[10] else { return .invalidReply }
        if reply[3] == 1 { return .unsupported }
        guard reply[3] == 0 else { return .invalidReply }
        let reading = Brightness.ddc(value: UInt16(reply[8]) << 8 | UInt16(reply[9]),
                                      maximum: UInt16(reply[6]) << 8 | UInt16(reply[7]))
        return reading.valid ? .measured(reading) : .invalidReply
    }
}
