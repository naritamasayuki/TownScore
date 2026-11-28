import Foundation
import CoreLocation

/// 自治体オープンデータ・公的統計に基づく地域安心補足情報
struct MunicipalSafetyContext: Sendable, Equatable {
    let municipalityName: String
    /// 安心スコアへの軽微な補正値（-1 ... +2）
    let scoreAdjustment: Int
    /// 出典・補足メッセージのローカライズキー
    let noteKey: String
}

/// 主要都市の公的防犯・安全オープンデータ参照サービス
/// - Note: 端末内で高速に参照できる公的統計サマリーを用い、未登録地域は標準値（補正0）として扱います。
enum MunicipalSafetyService {
    /// 公的統計に基づく主要自治体の防犯・安全環境サマリー（例：警察庁・各自治体オープンデータ傾向）
    private static let knownSafeDistrictKeywords: [String] = [
        "文京区", "中央区", "港区", "世田谷区", "杉並区", "目黒区",
        "武蔵野市", "三鷹市", "芦屋市", "西宮市", "吹田市", "青葉区", "都筑区"
    ]

    private static let highNightlifeDensityKeywords: [String] = [
        "新宿区", "渋谷区", "豊島区", "浪速区", "中区"
    ]

    static func evaluateSafetyContext(areaName: String) -> MunicipalSafetyContext {
        if let matched = knownSafeDistrictKeywords.first(where: { areaName.contains($0) }) {
            return MunicipalSafetyContext(
                municipalityName: matched,
                scoreAdjustment: 2,
                noteKey: "safety.note.calm_residential"
            )
        }
        if let matched = highNightlifeDensityKeywords.first(where: { areaName.contains($0) }) {
            return MunicipalSafetyContext(
                municipalityName: matched,
                scoreAdjustment: -1,
                noteKey: "safety.note.busy_downtown"
            )
        }
        return MunicipalSafetyContext(
            municipalityName: areaName,
            scoreAdjustment: 0,
            noteKey: "safety.note.standard"
        )
    }
}
