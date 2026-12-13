import XCTest
@testable import DimAwayCore

final class DDCReaderTests: XCTestCase {
    private func response(status: UInt8 = 0) -> [UInt8] {
        let data: [UInt8] = [0x6E, 0x88, 2, status, 0x10, 0, 0, 100, 0, 59]
        return data + [data.reduce(0x50, ^)]
    }

    func testStandardMonitorNeedsOneRead() {
        var reader = DDCReader()
        var attempts: [DDCProfile] = []
        let actual = reader.read { profile in
            attempts.append(profile)
            return .received(response() + [0])
        }
        XCTAssertEqual(attempts, [.standard])
        XCTAssertEqual(actual, .measured(.ddc(value: 59, maximum: 100)))
    }

    func testSlowReadUsesStandardChecksumAndCachesOnlyTheProfile() {
        var reader = DDCReader()
        var attempts: [DDCProfile] = []
        let measured = reader.read { profile in
            attempts.append(profile)
            if profile.offset == 0 && profile.length == 11 && profile.delayMS >= 250 {
                XCTAssertEqual(profile.query, [0x82, 1, 0x10, 0xAC])
                return .received(response())
            }
            return .received(Array(repeating: 0, count: profile.length))
        }
        XCTAssertEqual(measured.value, .ddc(value: 59, maximum: 100))
        XCTAssertEqual(reader.preferred, .slowZeroOffset)
        XCTAssertEqual(attempts.count, 6)
        attempts.removeAll()
        let newReading = reader.read { profile in
            attempts.append(profile)
            return .readFailed
        }
        XCTAssertEqual(attempts.first, .slowZeroOffset)
        XCTAssertEqual(attempts.count, DDCProfile.allCases.count)
        XCTAssertEqual(Set(attempts).count, attempts.count)
        XCTAssertEqual(newReading, .readFailed)
        XCTAssertNil(newReading.value)
    }

    func testFailureDiagnosticsAndNoPowerCommands() {
        var reader = DDCReader()
        XCTAssertEqual(reader.read { _ in .sendFailed }, .sendFailed)
        XCTAssertEqual(reader.read { _ in .received([0, 0]) }, .noReply)
        XCTAssertEqual(reader.read { profile in
            XCTAssertEqual(Array(profile.query.prefix(3)), [0x82, 0x01, 0x10])
            XCTAssertEqual(profile.query.count, 4)
            return profile == .standard ? .readFailed : .sendFailed
        }, .readFailed)
        var damaged = response()
        damaged[10] ^= 1
        XCTAssertEqual(reader.read { $0 == .standard ? .received(damaged) : .readFailed }, .invalidReply)
        XCTAssertNil(reader.preferred)
    }

    func testNoRetryAfterDisconnectOrExplicitUnsupported() {
        var reader = DDCReader()
        var count = 0
        XCTAssertEqual(reader.read { _ in count += 1; return .disconnected }, .noRoute)
        XCTAssertEqual(reader.read { _ in count += 1; return .received(response(status: 1)) }, .unsupported)
        XCTAssertEqual(count, 2)
    }
}
