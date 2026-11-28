import Foundation

/// Amazon アソシエイト用リンク生成ヘルパー
/// - Note: 日本ロケール時は共通アソシエイトID `shirokumacamp-22` を付与し、
///         海外ロケール時は `amazon.com` の検索URLを生成します。
enum AmazonAffiliateHelper {
    static let japanAssociateTag = "shirokumacamp-22"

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
