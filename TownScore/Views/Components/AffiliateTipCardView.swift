import SwiftUI

/// 防災・引っ越し・防犯のワンポイントアドバイスカード（PR表記付き Amazon アソシエイト導線）
struct AffiliateTipCardView: View {
    let primaryTopic: AffiliateRecommendationTopic
    let secondaryTopics: [AffiliateRecommendationTopic]

    init(
        hasHazardRisk: Bool,
        secondaryTopics: [AffiliateRecommendationTopic] = [.movingEssentials]
    ) {
        self.primaryTopic = hasHazardRisk ? .disasterCaution : .disasterStandard
        self.secondaryTopics = secondaryTopics
    }

    init(
        primaryTopic: AffiliateRecommendationTopic,
        secondaryTopics: [AffiliateRecommendationTopic] = []
    ) {
        self.primaryTopic = primaryTopic
        self.secondaryTopics = secondaryTopics
    }

    var body: some View {
        if let primaryURL = AmazonAffiliateHelper.searchURL(for: primaryTopic) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 12) {
                    Image(systemName: primaryTopic.symbolName)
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
                            Text(LocalizedStringKey(primaryTopic.localizedTitleKey))
                                .font(.subheadline.bold())
                        }

                        Text(LocalizedStringKey(primaryTopic.localizedBodyKey))
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Link(destination: primaryURL) {
                            Label(LocalizedStringKey(primaryTopic.localizedCTAKey), systemImage: "arrow.up.right.square")
                                .font(.caption.bold())
                        }
                        .padding(.top, 2)
                    }
                }

                if !secondaryTopics.isEmpty {
                    Divider()

                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(secondaryTopics) { topic in
                            if let url = AmazonAffiliateHelper.searchURL(for: topic) {
                                Link(destination: url) {
                                    HStack(spacing: 8) {
                                        Image(systemName: topic.symbolName)
                                            .font(.caption)
                                            .foregroundStyle(.tint)
                                            .frame(width: 18)
                                        Text(LocalizedStringKey(topic.localizedCTAKey))
                                            .font(.caption.bold())
                                        Spacer()
                                        Text("PR")
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                        Image(systemName: "arrow.up.right.square")
                                            .font(.caption2)
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
        }
    }
}
