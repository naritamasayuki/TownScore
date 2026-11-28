import Foundation
import CoreLocation

/// 公的データと周辺施設数から街のスコア・二つ名・コメントを算出するエンジン
final class TownScoringEngine: Sendable {
    private let hazardService: HazardTileService
    private let placeService: PlaceSearchService

    init(
        hazardService: HazardTileService = HazardTileService(),
        placeService: PlaceSearchService = PlaceSearchService()
    ) {
        self.hazardService = hazardService
        self.placeService = placeService
    }

    /// 座標を指定して非同期で採点を実行
    func scoreTown(at coordinate: CLLocationCoordinate2D, displayAreaName: String) async -> TownScoringResult {
        async let hazard = hazardService.analyzeHazard(at: coordinate)
        async let metrics = placeService.fetchMetrics(around: coordinate)

        let (hazardSummary, placeMetrics) = await (hazard, metrics)
        return Self.calculateResult(
            coordinate: coordinate,
            displayAreaName: displayAreaName,
            hazardSummary: hazardSummary,
            metrics: placeMetrics
        )
    }

    /// 純粋関数としての採点ロジック（ユニットテスト対象）
    static func calculateResult(
        coordinate: CLLocationCoordinate2D,
        displayAreaName: String,
        hazardSummary: HazardAnalysisSummary,
        metrics: PlaceSearchMetrics,
        now: Date = Date()
    ) -> TownScoringResult {
        let disaster = evaluateDisaster(hazard: hazardSummary)
        let shopping = evaluateShopping(metrics: metrics)
        let medical = evaluateMedical(metrics: metrics, areaName: displayAreaName)
        let transit = evaluateTransit(metrics: metrics)
        let livability = evaluateLivability(metrics: metrics)

        let details = [disaster, shopping, medical, transit, livability]
        let totalScore = min(100, max(0, details.reduce(0) { $0 + $1.score }))
        let rank = TownRank.from(totalScore: totalScore)
        let nickname = generateNickname(
            disaster: disaster.score,
            shopping: shopping.score,
            medical: medical.score,
            transit: transit.score,
            livability: livability.score,
            total: totalScore
        )

        return TownScoringResult(
            id: UUID(),
            displayAreaName: displayAreaName,
            latitude: coordinate.latitude,
            longitude: coordinate.longitude,
            totalScore: totalScore,
            rank: rank,
            nickname: nickname,
            categoryDetails: details,
            hazardSummary: hazardSummary,
            createdAt: now
        )
    }

    // MARK: - 個別評価ロジック（各20点満点）

    private static func evaluateDisaster(hazard: HazardAnalysisSummary) -> CategoryScoreDetail {
        var score = 18

        if hazard.hasFloodRisk { score -= 5 }
        if hazard.hasLandslideRisk { score -= 5 }
        if hazard.hasTsunamiRisk { score -= 5 }

        if let elevation = hazard.elevationMeters {
            if elevation >= 15.0 {
                score += 2
            } else if elevation < 3.0 {
                score -= 2
            }
        }

        score = max(4, min(20, score))

        // 法的リスク対策: 低スコアでもネガティブな断定表現を避ける
        let comment: String
        if !hazard.dataFetchSucceeded {
            comment = String(localized: "comment.disaster.fallback")
        } else if hazard.hasFloodRisk || hazard.hasLandslideRisk || hazard.hasTsunamiRisk {
            comment = String(localized: "comment.disaster.caution")
        } else if (hazard.elevationMeters ?? 0) >= 10.0 {
            comment = String(localized: "comment.disaster.high_ground")
        } else {
            comment = String(localized: "comment.disaster.good")
        }

        return CategoryScoreDetail(category: .disaster, score: score, comment: comment, spotCount: 0)
    }

    private static func evaluateShopping(metrics: PlaceSearchMetrics) -> CategoryScoreDetail {
        let count = metrics.supermarketAndConvenienceCount + metrics.drugstoreCount
        let score: Int
        switch count {
        case 12...: score = 20
        case 8..<12: score = 17
        case 5..<8: score = 14
        case 2..<5: score = 10
        case 1: score = 7
        default: score = 4
        }

        let comment: String
        if score >= 17 {
            comment = String(localized: "comment.shopping.excellent")
        } else if score >= 12 {
            comment = String(localized: "comment.shopping.good")
        } else {
            comment = String(localized: "comment.shopping.moderate")
        }

        return CategoryScoreDetail(category: .shopping, score: score, comment: comment, spotCount: count)
    }

    private static func evaluateMedical(metrics: PlaceSearchMetrics, areaName: String) -> CategoryScoreDetail {
        let count = metrics.hospitalAndClinicCount + metrics.policeCount
        var score: Int
        switch metrics.hospitalAndClinicCount {
        case 8...: score = 16
        case 4..<8: score = 13
        case 2..<4: score = 10
        case 1: score = 7
        default: score = 4
        }
        if metrics.policeCount > 0 {
            score += min(4, metrics.policeCount * 2)
        }
        let safetyContext = MunicipalSafetyService.evaluateSafetyContext(areaName: areaName)
        score = max(4, min(20, score + safetyContext.scoreAdjustment))

        let baseComment: String
        if score >= 16 {
            baseComment = String(localized: "comment.medical.excellent")
        } else if score >= 11 {
            baseComment = String(localized: "comment.medical.good")
        } else {
            baseComment = String(localized: "comment.medical.moderate")
        }
        let safetyNote = String(localized: String.LocalizationValue(safetyContext.noteKey))
        let comment = "\(baseComment) \(safetyNote)"

        return CategoryScoreDetail(category: .medical, score: score, comment: comment, spotCount: count)
    }

    private static func evaluateTransit(metrics: PlaceSearchMetrics) -> CategoryScoreDetail {
        var score = 4
        if let nearest = metrics.nearestStationDistanceMeters {
            switch nearest {
            case ..<350: score = 16
            case 350..<700: score = 13
            case 700..<1200: score = 10
            default: score = 7
            }
        }
        if metrics.stationCount >= 3 {
            score += 4
        } else if metrics.stationCount == 2 {
            score += 2
        } else if metrics.busStopCount >= 2 {
            score += 2
        }
        score = min(20, score)

        let comment: String
        if score >= 16 {
            comment = String(localized: "comment.transit.excellent")
        } else if score >= 11 {
            comment = String(localized: "comment.transit.good")
        } else {
            comment = String(localized: "comment.transit.moderate")
        }

        return CategoryScoreDetail(
            category: .transit,
            score: score,
            comment: comment,
            spotCount: metrics.stationCount + metrics.busStopCount
        )
    }

    private static func evaluateLivability(metrics: PlaceSearchMetrics) -> CategoryScoreDetail {
        let count = metrics.parkCount + metrics.cafeAndLibraryCount
        let score: Int
        switch count {
        case 10...: score = 20
        case 6..<10: score = 16
        case 3..<6: score = 12
        case 1..<3: score = 8
        default: score = 5
        }

        let comment: String
        if score >= 16 {
            comment = String(localized: "comment.livability.excellent")
        } else if score >= 11 {
            comment = String(localized: "comment.livability.good")
        } else {
            comment = String(localized: "comment.livability.moderate")
        }

        return CategoryScoreDetail(category: .livability, score: score, comment: comment, spotCount: count)
    }

    /// 5項目のバランスに応じた「街の二つ名」を自動生成
    static func generateNickname(
        disaster: Int,
        shopping: Int,
        medical: Int,
        transit: Int,
        livability: Int,
        total: Int
    ) -> String {
        if disaster >= 16 && shopping >= 15 && transit >= 14 {
            return String(localized: "nickname.all_rounder")
        }
        if shopping >= 16 && disaster < 12 {
            return String(localized: "nickname.urban_convenience")
        }
        if livability >= 15 && medical >= 14 {
            return String(localized: "nickname.family_healing")
        }
        if transit >= 16 && shopping >= 14 {
            return String(localized: "nickname.commuter_hub")
        }
        if disaster >= 16 && livability >= 14 {
            return String(localized: "nickname.safe_oasis")
        }
        if total >= 70 {
            return String(localized: "nickname.balanced_town")
        }
        return String(localized: "nickname.hidden_gem")
    }
}
