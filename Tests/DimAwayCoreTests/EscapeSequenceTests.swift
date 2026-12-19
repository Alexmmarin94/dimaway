import XCTest
import DimAwayCore

final class EscapeSequenceTests: XCTestCase {
    func testOnlyFifthReleaseFiresAndResets() {
        var sequence = EscapeSequence()
        for start in [0.0, 2.0] {
            for i in 0..<5 {
                XCTAssertEqual(sequence.release(at: start + Double(i) * 0.25), i == 4)
            }
        }
    }

    func testStaleAndDuplicateReleasesDoNotCount() {
        var sequence = EscapeSequence()
        for value in [0.0, 0.1, 0.15, 0.2, 4, 4, 4, 4, 4, 3.9, 4.5, 5, 6] {
            XCTAssertFalse(sequence.release(at: value))
        }
        XCTAssertTrue(sequence.release(at: 7))
    }

    func testLastFiveWithinWindowAfterSlowStart() {
        var sequence = EscapeSequence()
        for value in [0.0, 2, 2.5, 3, 3.5] {
            XCTAssertFalse(sequence.release(at: value))
        }
        XCTAssertTrue(sequence.release(at: 4))
    }
}
