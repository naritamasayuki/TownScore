import Foundation

/// AdMob 広告ユニット ID の環境別（Debug / Release）設定管理
enum AdMobConfiguration {
    /// Google 公式テスト用 App ID
    static let testAppID = "ca-app-pub-3940256099942544~1458002511"

    /// Google 公式テスト用広告ユニット ID
    static let testBannerUnitID = "ca-app-pub-3940256099942544/2934735716"
    static let testInterstitialUnitID = "ca-app-pub-3940256099942544/4411468910"
    static let testRewardedUnitID = "ca-app-pub-3940256099942544/1712485313"

    // 本番リリース用 AdMob 広告ユニット ID（あなたの街を採点します / iOS）
    private static let productionBannerUnitID = "ca-app-pub-4261439423960578/6527514666"
    private static let productionInterstitialUnitID = "ca-app-pub-4261439423960578/8962106315"
    private static let productionRewardedUnitID = "ca-app-pub-4261439423960578/6812913130"

    static var bannerUnitID: String {
        resolveUnitID(production: productionBannerUnitID, testFallback: testBannerUnitID)
    }

    static var interstitialUnitID: String {
        resolveUnitID(production: productionInterstitialUnitID, testFallback: testInterstitialUnitID)
    }

    static var rewardedUnitID: String {
        resolveUnitID(production: productionRewardedUnitID, testFallback: testRewardedUnitID)
    }

    /// テスト用 ID のままか判定（リリース前チェック用）
    static func isUsingTestIDs(
        isDebugBuild: Bool = currentIsDebugBuild(),
        productionBanner: String = productionBannerUnitID
    ) -> Bool {
        if isDebugBuild { return true }
        return productionBanner.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    static func resolveUnitID(
        production: String,
        testFallback: String,
        isDebugBuild: Bool = currentIsDebugBuild()
    ) -> String {
        if isDebugBuild {
            return testFallback
        }
        let trimmed = production.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? testFallback : trimmed
    }

    private static func currentIsDebugBuild() -> Bool {
        #if DEBUG
        return true
        #else
        return false
        #endif
    }
}
