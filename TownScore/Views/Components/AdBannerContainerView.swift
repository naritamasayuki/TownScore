import SwiftUI
import GoogleMobileAds

/// AdMob バナー広告を表示する SwiftUI ラッパー（Pro プラン購入時は非表示）
struct AdBannerContainerView: View {
    @State private var storeService = StoreService.shared

    var body: some View {
        if !storeService.isProUnlocked {
            VStack(spacing: 4) {
                BannerRepresentable(adUnitID: AdMobConfiguration.bannerUnitID)
                    .frame(height: 50)
                    .frame(maxWidth: .infinity)
                    .background(Color(.secondarySystemBackground))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("accessibility.ad_banner"))
        }
    }
}

private struct BannerRepresentable: UIViewRepresentable {
    let adUnitID: String

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: AdSizeBanner)
        banner.adUnitID = adUnitID
        banner.rootViewController = Self.rootViewController()
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {
        if uiView.rootViewController == nil {
            uiView.rootViewController = Self.rootViewController()
        }
    }

    private static func rootViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })?
            .rootViewController
    }
}
