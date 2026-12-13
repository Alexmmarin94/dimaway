/// Per-monitor read framing. A preset can change timing or reply layout,
/// never the selected display, control code or luminance write format.
public enum DDCProfile: String, Codable, CaseIterable {
    case standard, repeated, zeroOffset, exactLength, slow, slowZeroOffset, legacy

    public var delayMS: UInt32 {
        switch self {
        case .standard: return 50
        case .repeated, .legacy: return 90
        case .zeroOffset: return 75
        case .exactLength: return 120
        case .slow: return 250
        case .slowZeroOffset: return 300
        }
    }

    public var offset: UInt32 {
        switch self {
        case .zeroOffset, .slowZeroOffset, .legacy: return 0
        default: return 0x51
        }
    }

    public var length: Int {
        switch self {
        case .standard, .repeated, .slow: return 12
        default: return 11
        }
    }

    public var repeatQuery: Bool { self == .repeated || self == .legacy }

    public var query: [UInt8] {
        var packet = Luminance.query
        // Preserve the alternate checksum from the previous release as a
        // last resort. Try the standard checksum at offset zero first.
        if self == .legacy { packet[3] ^= 0x51 }
        return packet
    }
}

public struct DDCReader {
    public enum Transfer {
        case sendFailed, readFailed, received([UInt8]), disconnected
    }

    public private(set) var preferred: DDCProfile?
    public init(preferred: DDCProfile? = nil) { self.preferred = preferred }

    public mutating func read(_ transfer: (DDCProfile) -> Transfer) -> BrightnessProbe {
        var profiles = DDCProfile.allCases
        if let preferred {
            profiles.removeAll { $0 == preferred }
            profiles.insert(preferred, at: 0)
        }
        var failure = BrightnessProbe.sendFailed
        for profile in profiles {
            switch transfer(profile) {
            case .disconnected: return .noRoute
            case .sendFailed: continue
            case .readFailed:
                if failure == .sendFailed { failure = .readFailed }
            case .received(let reply):
                let result = Luminance.probe(reply)
                if result.value != nil {
                    preferred = profile
                    return result
                }
                if result == .unsupported { return result }
                if failure != .invalidReply { failure = result }
            }
        }
        return failure
    }
}
