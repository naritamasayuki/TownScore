import Foundation

/// おすすめ商品カテゴリ（防災・引っ越し・防犯）
enum AffiliateRecommendationTopic: String, CaseIterable, Identifiable {
    case disasterCaution
    case disasterStandard
    case movingEssentials
    case homeSecurity

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .disasterCaution, .disasterStandard:
            return "backpack.fill"
        case .movingEssentials:
            return "shippingbox.fill"
        case .homeSecurity:
            return "lock.shield.fill"
        }
    }

    var searchKeyword: String {
        switch self {
        case .disasterCaution:
            return String(localized: "affiliate.keyword.emergency_kit")
        case .disasterStandard:
            return String(localized: "affiliate.keyword.disaster_bag")
        case .movingEssentials:
            return String(localized: "affiliate.keyword.moving_essentials")
        case .homeSecurity:
            return String(localized: "affiliate.keyword.home_security")
        }
    }

    var localizedTitleKey: String {
        switch self {
        case .disasterCaution, .disasterStandard:
            return "affiliate.tip.title"
        case .movingEssentials:
            return "affiliate.moving.title"
        case .homeSecurity:
            return "affiliate.security.title"
        }
    }

    var localizedBodyKey: String {
        switch self {
        case .disasterCaution:
            return "affiliate.tip.caution_body"
        case .disasterStandard:
            return "affiliate.tip.normal_body"
        case .movingEssentials:
            return "affiliate.moving.body"
        case .homeSecurity:
            return "affiliate.security.body"
        }
    }

    var localizedCTAKey: String {
        switch self {
        case .disasterCaution, .disasterStandard:
            return "affiliate.tip.cta"
        case .movingEssentials:
            return "affiliate.moving.cta"
        case .homeSecurity:
            return "affiliate.security.cta"
        }
    }
}

/// Amazon アソシエイト用リンク生成ヘルパー
/// - Note: 日本ロケール時は共通アソシエイトID `shirokumacamp-22` を付与し、
///         海外ロケール時は `amazon.com` の検索URLを生成します。
enum AmazonAffiliateHelper {
    static let japanAssociateTag = "shirokumacamp-22"

    /// トピックに対応したアフィリエイト検索URLを生成
    static func searchURL(for topic: AffiliateRecommendationTopic, locale: Locale = .current) -> URL? {
        searchURL(keyword: topic.searchKeyword, locale: locale)
    }

    /// 検索キーワードからアフィリエイト対応の商品検索URLを生成
    static func searchURL(keyword: String, locale: Locale = .current) -> URL? {
        let trimmed = keyword.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }

        let isJapanLocale = locale.region?.identifier.uppercased() == "JP"
            || locale.language.languageCode?.identifier == "ja"

        var components = URLComponents()
        components.scheme = "https"
        components.host = isJapanLocale ? "www.amazon.co.jp" : "www.amazon.com"
        components.path = "/s"

        var queryItems = [URLQueryItem(name: "k", value: trimmed)]
        if isJapanLocale {
            queryItems.append(URLQueryItem(name: "tag", value: japanAssociateTag))
        }
        components.queryItems = queryItems
        return components.url
    }
}
