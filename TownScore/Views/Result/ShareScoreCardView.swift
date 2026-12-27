import SwiftUI

/// SNSシェア用の診断カードビュー（ImageRenderer で画像化して共有）
struct ShareScoreCardView: View {
    let result: TownScoringResult

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("app.title")
                        .font(.caption.bold())
                        .foregroundStyle(.white.opacity(0.85))
                    Text(result.displayAreaName)
                        .font(.title2.bold())
                        .foregroundStyle(.white)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 4) {
                    Text(result.rank.localizedBadgeText)
                        .font(.headline.bold())
                        .foregroundStyle(.indigo)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(.white, in: Capsule())

                    Text(String(format: String(localized: "score.deviation_format"), result.estimatedDeviationValue))
                        .font(.caption.bold())
                        .foregroundStyle(.indigo)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 3)
                        .background(.yellow, in: Capsule())
                }
            }

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text("\(result.totalScore)")
                    .font(.system(size: 56, weight: .heavy, design: .rounded))
                    .foregroundStyle(.white)
                Text("score.unit_points_out_of_100")
                    .font(.subheadline.bold())
                    .foregroundStyle(.white.opacity(0.85))
            }

            Text(result.nickname)
                .font(.headline.bold())
                .foregroundStyle(.yellow)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 10))

            RadarChartView(details: result.categoryDetails, accentColor: .blue)
                .frame(height: 220)
                .padding(12)
                .background(.white, in: RoundedRectangle(cornerRadius: 16))

            // App Store ダウンロード導線バナー
            VStack(spacing: 3) {
                Label("share.card.appstore_cta", systemImage: "arrow.down.app.fill")
                    .font(.caption.bold())
                    .foregroundStyle(.white)
                Text(AppStoreLinkHelper.storeShortDisplayURL)
                    .font(.caption2.monospaced())
                    .foregroundStyle(.white.opacity(0.88))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .frame(maxWidth: .infinity)
            .background(.white.opacity(0.14), in: RoundedRectangle(cornerRadius: 10))

            Text("share.card.footer")
                .font(.caption2)
                .foregroundStyle(.white.opacity(0.8))
        }
        .padding(22)
        .frame(width: 360)
        .background(
            LinearGradient(
                colors: [Color.indigo, Color.blue.opacity(0.85)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        )
        .clipShape(RoundedRectangle(cornerRadius: 24))
    }
}
