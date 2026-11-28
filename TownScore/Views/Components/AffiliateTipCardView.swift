import SwiftUI

/// 防災・暮らしのワンポイントアドバイスカード（PR表記付き Amazon アソシエイト導線）
struct AffiliateTipCardView: View {
    let hasHazardRisk: Bool

    private var searchKeyword: String {
        hasHazardRisk
            ? String(localized: "affiliate.keyword.emergency_kit")
            : String(localized: "affiliate.keyword.disaster_bag")
    }

    var body: some View {
        if let url = AmazonAffiliateHelper.searchURL(keyword: searchKeyword) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "backpack.fill")
                    .font(.title2)
                    .foregroundStyle(.orange)
                    .padding(10)
                    .background(Color.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text("PR")
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.secondary.opacity(0.2), in: Capsule())
                        Text("affiliate.tip.title")
                            .font(.subheadline.bold())
                    }

                    Text(hasHazardRisk ? "affiliate.tip.caution_body" : "affiliate.tip.normal_body")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Link(destination: url) {
                        Label("affiliate.tip.cta", systemImage: "arrow.up.right.square")
                            .font(.caption.bold())
                    }
                    .padding(.top, 2)
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
        }
    }
}
