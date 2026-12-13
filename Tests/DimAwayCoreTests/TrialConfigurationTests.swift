import XCTest
@testable import DimAwayCore

final class TrialConfigurationTests: XCTestCase {
    let a = Display(id: 1, name: "Monitor", key: "a", portrait: false)
    let b = Display(id: 2, name: "Monitor", key: "b", portrait: true)

    func testRememberAfterRelaunchWithChangedOrderingAndIDs() throws {
        let ready = try XCTUnwrap(TrialConfiguration([a, b], modes: [:]))
        let saved = try JSONEncoder().encode(ready)
        let loaded = try JSONDecoder().decode(TrialConfiguration.self, from: saved)
        let reconnected = Display(id: 300, name: "Monitor", key: "a", portrait: false)
        XCTAssertEqual(loaded, TrialConfiguration([b, reconnected], modes: ["a": .automatic]))
    }

    func testChangedSetupRequiresAnotherTrial() {
        let ready = TrialConfiguration([a, b], modes: [:])
        XCTAssertNotEqual(ready, TrialConfiguration([a], modes: [:]))
        XCTAssertNotEqual(ready, TrialConfiguration([a, b], modes: ["a": .overlay]))
        let rotated = Display(id: 2, name: "Monitor", key: "b", portrait: false)
        XCTAssertNotEqual(ready, TrialConfiguration([a, rotated], modes: [:]))
    }

    func testNeverRememberUnknownOrAmbiguousDisplays() {
        let unknown = Display(id: 3, name: "Monitor", key: nil, portrait: false)
        XCTAssertNil(TrialConfiguration([], modes: [:]))
        XCTAssertNil(TrialConfiguration([a, a], modes: [:]))
        XCTAssertNil(TrialConfiguration([a, unknown], modes: [:]))
    }
}
