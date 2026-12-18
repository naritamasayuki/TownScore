import Foundation

/// App Store 公開ページや SNS シェア導線を一元管理するヘルパー
enum AppStoreLinkHelper {
    /// App Store 公開URL（Apple ID: 6840305744）
    static let storeURLString = "https://apps.apple.com/app/id6840305744"
    static let storeShortDisplayURL = "apps.apple.com/app/id6840305744"

    static var storeURL: URL? {
        URL(string: storeURLString)
    }

    /// 単独採点結果の SNS シェア用本文を生成
    static func scoreShareMessage(areaName: String, totalScore: Int) -> String {
        String(
            format: String(localized: "share.message.single_format"),
            areaName,
            totalScore,
            storeURLString
        )
    }

    /// 「2つの街の対決」結果の SNS シェア用本文を生成
    static func comparisonShareMessage(
        firstArea: String,
        firstScore: Int,
        secondArea: String,
        secondScore: Int
    ) -> String {
        String(
            format: String(localized: "share.message.comparison_format"),
            firstArea,
            firstScore,
            secondArea,
            secondScore,
            storeURLString
        )
    }
}
