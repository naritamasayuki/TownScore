import XCTest
import CoreLocation
@testable import TownScore

final class TownComparisonTests: XCTestCase {
    func testCompareTwoTownsCalculatesWinnerAndCategoryDiffs() {
        let townA = TownScoringResult(
            id: UUID(),
            displayAreaName: "街A周辺",
            latitude: 35.68,
            longitude: 139.76,
            totalScore: 84,
            rank: .a,
            nickname: "テストA",
            categoryDetails: [
                CategoryScoreDetail(category: .disaster, score: 18, comment: "", spotCount: 0),
                CategoryScoreDetail(category: .shopping, score: 16, comment: "", spotCount: 5),
                CategoryScoreDetail(category: .medical, score: 16, comment: "", spotCount: 4),
                CategoryScoreDetail(category: .transit, score: 18, comment: "", spotCount: 3),
                CategoryScoreDetail(category: .livability, score: 16, comment: "", spotCount: 6),
            ],
            hazardSummary: HazardAnalysisSummary(
                elevationMeters: 15,
                hasFloodRisk: false,
                hasLandslideRisk: false,
                hasTsunamiRisk: false,
                dataFetchSucceeded: true
            ),
            createdAt: Date()
        )

        let townB = TownScoringResult(
            id: UUID(),
            displayAreaName: "街B周辺",
            latitude: 35.65,
            longitude: 139.70,
            totalScore: 76,
            rank: .a,
            nickname: "テストB",
            categoryDetails: [
                CategoryScoreDetail(category: .disaster, score: 12, comment: "", spotCount: 0),
                CategoryScoreDetail(category: .shopping, score: 18, comment: "", spotCount: 10),
                CategoryScoreDetail(category: .medical, score: 16, comment: "", spotCount: 4),
                CategoryScoreDetail(category: .transit, score: 16, comment: "", spotCount: 2),
                CategoryScoreDetail(category: .livability, score: 14, comment: "", spotCount: 4),
            ],
            hazardSummary: HazardAnalysisSummary(
                elevationMeters: 5,
                hasFloodRisk: true,
                hasLandslideRisk: false,
                hasTsunamiRisk: false,
                dataFetchSucceeded: true
            ),
            createdAt: Date()
        )

        let summary = TownComparisonSummary.compare(first: townA, second: townB)
        XCTAssertEqual(summary.overallWinner, .first)
        XCTAssertEqual(summary.scoreDifference, 8)
        XCTAssertEqual(summary.categoryItems.first(where: { $0.category == .disaster })?.winner, .first)
        XCTAssertEqual(summary.categoryItems.first(where: { $0.category == .shopping })?.winner, .second)
        XCTAssertEqual(summary.categoryItems.first(where: { $0.category == .medical })?.winner, .tie)
    }

    @MainActor
    func testCompassCardinalLabelBoundaries() {
        XCTAssertEqual(CompassHeadingProvider.cardinalLabel(for: 0), String(localized: "direction.n"))
        XCTAssertEqual(CompassHeadingProvider.cardinalLabel(for: 90), String(localized: "direction.e"))
        XCTAssertEqual(CompassHeadingProvider.cardinalLabel(for: 180), String(localized: "direction.s"))
        XCTAssertEqual(CompassHeadingProvider.cardinalLabel(for: 270), String(localized: "direction.w"))
    }
}
