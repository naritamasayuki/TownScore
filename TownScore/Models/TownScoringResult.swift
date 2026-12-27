import Foundation
import CoreLocation

/// 総合ランク評価
enum TownRank: String, Codable, Sendable {
    case s = "S"
    case a = "A"
    case b = "B"
    case c = "C"
    case d = "D"

    static func from(totalScore: Int) -> TownRank {
        switch totalScore {
        case 85...100: return .s
        case 70..<85: return .a
        case 55..<70: return .b
        case 40..<55: return .c
        default: return .d
        }
    }

    var localizedBadgeText: String {
        String(format: String(localized: "rank.badge_format"), rawValue)
    }
}

/// 個別カテゴリの採点詳細
struct CategoryScoreDetail: Codable, Hashable, Sendable {
    let category: ScoreCategory
    let score: Int
    let comment: String
    let spotCount: Int
}

/// ハザード・標高の解析サマリー
struct HazardAnalysisSummary: Codable, Hashable, Sendable {
    let elevationMeters: Double?
    let hasFloodRisk: Bool
    let hasLandslideRisk: Bool
    let hasTsunamiRisk: Bool
    let dataFetchSucceeded: Bool
}

/// 街の採点結果モデル
struct TownScoringResult: Identifiable, Hashable, Sendable {
    let id: UUID
    /// プライバシー保護のため抽象化されたエリア名（例: 「渋谷区周辺」「東京駅周辺」）
    let displayAreaName: String
    let latitude: Double
    let longitude: Double
    let totalScore: Int
    let rank: TownRank
    let nickname: String
    let categoryDetails: [CategoryScoreDetail]
    let hazardSummary: HazardAnalysisSummary
    let createdAt: Date

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    /// 総合スコアから算出する推定街偏差値（30〜75）
    var estimatedDeviationValue: Int {
        let raw = 50.0 + Double(totalScore - 65) * 0.65
        return max(30, min(75, Int(raw.rounded())))
    }

    func score(for category: ScoreCategory) -> Int {
        categoryDetails.first(where: { $0.category == category })?.score ?? 0
    }
}
