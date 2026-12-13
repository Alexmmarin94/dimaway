import XCTest
@testable import DimAwayCore

final class DisplayTests: XCTestCase {
    func testGetAndSetLuminanceFrames() {
        XCTAssertEqual(Luminance.query, [0x82, 0x01, 0x10, 0xAC])
        XCTAssertEqual(Luminance.set(0), [0x84, 0x03, 0x10, 0, 0, 0xA8])
        XCTAssertEqual(Luminance.set(0x10A), [0x84, 0x03, 0x10, 1, 10, 0xA3])
    }

    private func frame(status: UInt8 = 0, code: UInt8 = 0x10,
                       maximum: UInt8 = 100, current: UInt8 = 73) -> [UInt8] {
        let header: [UInt8] = [0x6E, 0x88, 2, status, code, 0, 0, maximum, 0, current]
        return header + [header.reduce(0x50, ^), 0]
    }

    func testDecodeLuminanceAndBridgeLengthQuirk() {
        var bytes = frame()
        XCTAssertEqual(Luminance.decode(bytes), .ddc(value: 73, maximum: 100))
        bytes[1] = 0x51
        XCTAssertEqual(Luminance.decode(bytes), .ddc(value: 73, maximum: 100))
        bytes[6] = 3
        bytes[8] = 1
        bytes[10] ^= 2
        XCTAssertEqual(Luminance.decode(bytes), .ddc(value: 329, maximum: 868))
    }

    func testDistinguishUnsupportedFromCorruptedOrMissingReplies() throws {
        XCTAssertEqual(Luminance.probe(frame(status: 1)), .unsupported)
        var corrupted = frame(status: 1)
        corrupted[10] ^= 0x80
        XCTAssertEqual(Luminance.probe(corrupted), .invalidReply)
        XCTAssertEqual(Luminance.probe(Array(repeating: 0, count: 12)), .noReply)
        let result = Luminance.probe(Array(frame().prefix(11)))
        XCTAssertEqual(result, .measured(.ddc(value: 73, maximum: 100)))
        let encoded = try JSONEncoder().encode(result)
        XCTAssertEqual(try JSONDecoder().decode(BrightnessProbe.self, from: encoded), result)
    }

    func testRejectInvalidReplies() {
        XCTAssertNil(Luminance.decode([]))
        XCTAssertNil(Luminance.decode(Array(frame().prefix(10))))
        XCTAssertNil(Luminance.decode(frame(status: 1)))
        XCTAssertNil(Luminance.decode(frame(code: 0x12)))
        XCTAssertNil(Luminance.decode(frame(maximum: 0, current: 0)))
        XCTAssertNil(Luminance.decode(frame(current: 101)))
        var bytes = frame()
        bytes[9] = 0
        XCTAssertNil(Luminance.decode(bytes))
    }

    func testValidateBackups() {
        XCTAssertFalse(Brightness.native(.nan).valid)
        XCTAssertFalse(Brightness.native(1.1).valid)
        XCTAssertFalse(Brightness.ddc(value: 60, maximum: 100).matches(.ddc(value: 60, maximum: 90)))
        XCTAssertFalse(Gamma(red: [0, 1], green: [1], blue: [0, 1]).valid)
        XCTAssertFalse(Gamma(red: [.nan, 1], green: [0, 1], blue: [0, 1]).valid)
        let black = Gamma(red: [0, 0], green: [0, 0], blue: [0, 0])
        XCTAssertFalse(Backup(gamma: black).valid)
        XCTAssertFalse(Backup().valid)
    }
}
