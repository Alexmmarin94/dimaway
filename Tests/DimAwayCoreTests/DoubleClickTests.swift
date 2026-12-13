import XCTest
import DimAwayCore

final class DoubleClickTests: XCTestCase {
    func testOneClickDoesNothingAndPairFiresOnce() {
        var detector = DoubleClick()
        XCTAssertFalse(detector.release(at: 1, x: 90, y: 120, interval: 0.5))
        XCTAssertTrue(detector.release(at: 1.3, x: 92, y: 121, interval: 0.5))
        XCTAssertFalse(detector.release(at: 1.4, x: 92, y: 121, interval: 0.5))
    }

    func testRespectsIntervalAndLocation() {
        var detector = DoubleClick()
        XCTAssertFalse(detector.release(at: 1, x: 0, y: 0, interval: 0.3))
        XCTAssertFalse(detector.release(at: 1.5, x: 0, y: 0, interval: 0.3))
        XCTAssertFalse(detector.release(at: 1.6, x: 40, y: 0, interval: 0.3))
        XCTAssertTrue(detector.release(at: 2, x: 40, y: 0, interval: 0.6))
    }
}
