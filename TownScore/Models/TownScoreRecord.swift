import Foundation
import SwiftData

/// 端末内に永続化する採点履歴モデル（SwiftData）
@Model
final class TownScoreRecord {
    @Attribute(.unique) var id: UUID
    var displayAreaName: String
    var latitude: Double
    var longitude: Double
    var totalScore: Int
    var rankRawValue: String
    var nickname: String
    var disasterScore: Int
    var shoppingScore: Int
    var medicalScore: Int
    var transitScore: Int
    var livabilityScore: Int
    var disasterComment: String
    var shoppingComment: String
    var medicalComment: String
    var transitComment: String
    var livabilityComment: String
    var elevationMeters: Double?
    var hasFloodRisk: Bool
    var hasLandslideRisk: Bool
    var hasTsunamiRisk: Bool
    var inspectionMemo: String = ""
    var facingDirection: String = ""
    var createdAt: Date

    init(from result: TownScoringResult) {
        self.id = result.id
        self.displayAreaName = result.displayAreaName
        self.latitude = result.latitude
        self.longitude = result.longitude
        self.totalScore = result.totalScore
        self.rankRawValue = result.rank.rawValue
        self.nickname = result.nickname
        self.disasterScore = result.score(for: .disaster)
        self.shoppingScore = result.score(for: .shopping)
        self.medicalScore = result.score(for: .medical)
        self.transitScore = result.score(for: .transit)
        self.livabilityScore = result.score(for: .livability)
        self.disasterComment = result.categoryDetails.first(where: { $0.category == .disaster })?.comment ?? ""
        self.shoppingComment = result.categoryDetails.first(where: { $0.category == .shopping })?.comment ?? ""
        self.medicalComment = result.categoryDetails.first(where: { $0.category == .medical })?.comment ?? ""
        self.transitComment = result.categoryDetails.first(where: { $0.category == .transit })?.comment ?? ""
        self.livabilityComment = result.categoryDetails.first(where: { $0.category == .livability })?.comment ?? ""
        self.elevationMeters = result.hazardSummary.elevationMeters
        self.hasFloodRisk = result.hazardSummary.hasFloodRisk
        self.hasLandslideRisk = result.hazardSummary.hasLandslideRisk
        self.hasTsunamiRisk = result.hazardSummary.hasTsunamiRisk
        self.createdAt = result.createdAt
    }

    /// 表示用の TownScoringResult へ変換
    func toScoringResult() -> TownScoringResult {
        let details: [CategoryScoreDetail] = [
            CategoryScoreDetail(category: .disaster, score: disasterScore, comment: disasterComment, spotCount: 0),
            CategoryScoreDetail(category: .shopping, score: shoppingScore, comment: shoppingComment, spotCount: 0),
            CategoryScoreDetail(category: .medical, score: medicalScore, comment: medicalComment, spotCount: 0),
            CategoryScoreDetail(category: .transit, score: transitScore, comment: transitComment, spotCount: 0),
            CategoryScoreDetail(category: .livability, score: livabilityScore, comment: livabilityComment, spotCount: 0)
        ]
        return TownScoringResult(
            id: id,
            displayAreaName: displayAreaName,
            latitude: latitude,
            longitude: longitude,
            totalScore: totalScore,
            rank: TownRank(rawValue: rankRawValue) ?? TownRank.from(totalScore: totalScore),
            nickname: nickname,
            categoryDetails: details,
            hazardSummary: HazardAnalysisSummary(
                elevationMeters: elevationMeters,
                hasFloodRisk: hasFloodRisk,
                hasLandslideRisk: hasLandslideRisk,
                hasTsunamiRisk: hasTsunamiRisk,
                dataFetchSucceeded: true
            ),
            createdAt: createdAt
        )
    }
}
