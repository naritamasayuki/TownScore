import XCTest
import CoreLocation
@testable import TownScore

final class TownScoringEngineTests: XCTestCase {
    func testCalculateResultHighScoreAndRankS() {
        let hazard = HazardAnalysisSummary(
            elevationMeters: 22.5,
            hasFloodRisk: false,
            hasLandslideRisk: false,
            hasTsunamiRisk: false,
            dataFetchSucceeded: true
        )
        let metrics = PlaceSearchMetrics(
            supermarketAndConvenienceCount: 10,
            drugstoreCount: 4,
            hospitalAndClinicCount: 9,
            policeCount: 2,
            stationCount: 4,
            busStopCount: 5,
            nearestStationDistanceMeters: 200,
            parkCount: 6,
            cafeAndLibraryCount: 6
        )

        let result = TownScoringEngine.calculateResult(
            coordinate: CLLocationCoordinate2D(latitude: 35.6812, longitude: 139.7671),
            displayAreaName: "東京都 千代田区周辺",
            hazardSummary: hazard,
            metrics: metrics
        )

        XCTAssertEqual(result.totalScore, 100)
        XCTAssertEqual(result.rank, .s)
        XCTAssertEqual(result.categoryDetails.count, 5)
    }

    func testLowDisasterScoreAvoidsNegativeDefinitiveWords() {
        let hazard = HazardAnalysisSummary(
            elevationMeters: 1.0,
            hasFloodRisk: true,
            hasLandslideRisk: true,
            hasTsunamiRisk: true,
            dataFetchSucceeded: true
        )
        let metrics = PlaceSearchMetrics(
            supermarketAndConvenienceCount: 0,
            drugstoreCount: 0,
            hospitalAndClinicCount: 0,
            policeCount: 0,
            stationCount: 0,
            busStopCount: 0,
            nearestStationDistanceMeters: nil,
            parkCount: 0,
            cafeAndLibraryCount: 0
        )

        let result = TownScoringEngine.calculateResult(
            coordinate: CLLocationCoordinate2D(latitude: 35.65, longitude: 139.80),
            displayAreaName: "テストエリア周辺",
            hazardSummary: hazard,
            metrics: metrics
        )

        let disasterDetail = result.categoryDetails.first { $0.category == .disaster }
        XCTAssertNotNil(disasterDetail)
        XCTAssertFalse(disasterDetail?.comment.contains("危険") ?? true)
        XCTAssertFalse(disasterDetail?.comment.contains("住むべきではない") ?? true)
    }
}
