import XCTest
@testable import TripleTile

final class DifficultyTests: XCTestCase {

    func test_curve_clampsTraySlots_easierForEarlyLevels() {
        // Compiled defaults: easyLevels=3, easyValue=8, standardValue=7.
        // Production loads bigger numbers from difficulty.json (5/9/8) but
        // tests assert against the compiled defaults so they don't depend
        // on the resource being bundled.
        let curve = DifficultyCurve()
        XCTAssertEqual(curve.difficulty(for: 1).traySlots, 8)
        XCTAssertEqual(curve.difficulty(for: 3).traySlots, 8)
        XCTAssertEqual(curve.difficulty(for: 4).traySlots, 7)
        XCTAssertEqual(curve.difficulty(for: 50).traySlots, 7)
    }

    func test_curve_increasesIconTypesWithLevel_butClamps() {
        let curve = DifficultyCurve()
        XCTAssertEqual(curve.difficulty(for: 1).numIconTypes, 3)
        XCTAssertEqual(curve.difficulty(for: 4).numIconTypes, 4)
        XCTAssertEqual(curve.difficulty(for: 100).numIconTypes, 8) // hard cap
    }

    func test_curve_eventChance_startsLater() {
        let curve = DifficultyCurve()
        XCTAssertEqual(curve.difficulty(for: 1).eventChance, 0)
        XCTAssertEqual(curve.difficulty(for: 3).eventChance, 0)
        XCTAssertGreaterThan(curve.difficulty(for: 5).eventChance, 0)
        XCTAssertLessThanOrEqual(curve.difficulty(for: 100).eventChance, 0.5)
    }

    func test_curve_neverProducesInvalidValues_acrossAHundredLevels() {
        let curve = DifficultyCurve()
        for level in 1...100 {
            let d = curve.difficulty(for: level)
            XCTAssertGreaterThanOrEqual(d.traySlots, 5)
            XCTAssertGreaterThanOrEqual(d.numIconTypes, 2)
            XCTAssertGreaterThanOrEqual(d.numGroups, d.numIconTypes,
                "level \(level): need at least one group per icon type")
            XCTAssertGreaterThanOrEqual(d.numLayers, 1)
            XCTAssertGreaterThanOrEqual(d.overlapDensity, 0)
            XCTAssertLessThanOrEqual(d.overlapDensity, 1)
            XCTAssertGreaterThanOrEqual(d.eventChance, 0)
            XCTAssertLessThanOrEqual(d.eventChance, 1)
        }
    }

    func test_ease_lowersDifficulty_byAtLeastOneStep() {
        let curve = DifficultyCurve()
        let d = curve.difficulty(for: 10)
        let eased = curve.ease(d)
        let easier = (eased.numLayers < d.numLayers) ||
                     (eased.numGroups < d.numGroups) ||
                     (eased.numIconTypes < d.numIconTypes) ||
                     (eased.eventChance < d.eventChance)
        XCTAssertTrue(easier, "ease() should reduce at least one dial")
    }
}
