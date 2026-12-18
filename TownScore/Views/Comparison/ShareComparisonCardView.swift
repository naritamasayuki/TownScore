import SwiftUI

/// 「2つの街の対決」SNSシェア用カードビュー（ImageRenderer で画像化して共有）
struct ShareComparisonCardView: View {
    let summary: TownComparisonSummary

    var body: some View {
        VStack(spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("app.title")
                        .font(.caption.bold())
                        .foregroundStyle(.white.opacity(0.85))
                    Text("share.comparison.card_title")
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                }
                Spacer()
                Text("share.comparison.badge")
                    .font(.caption.bold())
                    .foregroundStyle(.indigo)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(.white, in: Capsule())
            }

            HStack(spacing: 10) {
                townScorePill(
                    name: summary.first.displayAreaName,
                    score: summary.first.totalScore,
                    isWinner: summary.overallWinner == .first,
                    badgeColor: .cyan
                )

                Text("VS")
                    .font(.caption.weight(.black))
                    .foregroundStyle(.yellow)

                townScorePill(
                    name: summary.second.displayAreaName,
                    score: summary.second.totalScore,
                    isWinner: summary.overallWinner == .second,
                    badgeColor: .orange
                )
            }

            Text(winnerHeadline)
                .font(.subheadline.bold())
                .foregroundStyle(.yellow)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity)
                .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 10))

            RadarChartView(
                details: summary.first.categoryDetails,
                accentColor: .blue,
                secondaryDetails: summary.second.categoryDetails,
                secondaryColor: .orange
            )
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

    private var winnerHeadline: String {
        switch summary.overallWinner {
        case .first:
            return String(
                format: String(localized: "comparison.winner_format"),
                summary.first.displayAreaName,
                summary.scoreDifference
            )
        case .second:
            return String(
                format: String(localized: "comparison.winner_format"),
                summary.second.displayAreaName,
                summary.scoreDifference
            )
        case .tie:
            return String(localized: "comparison.winner_tie")
        }
    }

    private func townScorePill(
        name: String,
        score: Int,
        isWinner: Bool,
        badgeColor: Color
    ) -> some View {
        VStack(spacing: 4) {
            Text(name)
                .font(.caption.bold())
                .foregroundStyle(.white)
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text("\(score)")
                    .font(.title.weight(.heavy).monospacedDigit())
                    .foregroundStyle(.white)
                Text("score.unit_points")
                    .font(.caption2.bold())
                    .foregroundStyle(.white.opacity(0.85))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(badgeColor.opacity(isWinner ? 0.35 : 0.2))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(isWinner ? Color.yellow : Color.white.opacity(0.25), lineWidth: isWinner ? 1.5 : 1)
                )
        )
    }
}
