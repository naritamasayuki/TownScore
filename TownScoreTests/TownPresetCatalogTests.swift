import XCTest
@testable import TownScore

final class TownPresetCatalogTests: XCTestCase {
    func testCatalogHasTwentyTownsAndRegionFilters() {
        XCTAssertEqual(TownPresetCatalog.allTowns.count, 20)
        XCTAssertFalse(TownPresetCatalog.towns(for: .kanto).isEmpty)
        XCTAssertFalse(TownPresetCatalog.towns(for: .kansai).isEmpty)
        XCTAssertFalse(TownPresetCatalog.towns(for: .regional).isEmpty)
    }

    func testRandomTownExcludesPreviousTown() {
        let excluded = TownPresetCatalog.allTowns[0]
        for _ in 0..<20 {
            let picked = TownPresetCatalog.randomTown(for: .all, excludingID: excluded.id)
            XCTAssertNotEqual(picked.id, excluded.id)
        }
    }

    func testEstimatedDeviationValueClampedWithinExpectedRange() {
        let low = makeDummyResult(totalScore: 0)
        let mid = makeDummyResult(totalScore: 65)
        let high = makeDummyResult(totalScore: 100)

        XCTAssertEqual(low.estimatedDeviationValue, 30)
        XCTAssertEqual(mid.estimatedDeviationValue, 50)
        XCTAssertEqual(high.estimatedDeviationValue, 73)
    }

    private func makeDummyResult(totalScore: Int) -> TownScoringResult {
        TownScoringResult(
            id: UUID(),
            displayAreaName: "テスト駅周辺",
            latitude: 35.6812,
            longitude: 139.7671,
            totalScore: totalScore,
            rank: TownRank.from(totalScore: totalScore),
            nickname: "テスト",
            categoryDetails: [],
            hazardSummary: HazardAnalysisSummary(
                elevationMeters: nil,
                hasFloodRisk: false,
                hasLandslideRisk: false,
                hasTsunamiRisk: false,
                dataFetchSucceeded: true
            ),
            createdAt: Date()
        )
    }
}
