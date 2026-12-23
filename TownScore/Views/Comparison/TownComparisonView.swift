import Foundation
import SwiftUI
import SwiftData

/// 2つの街の比較勝敗
enum ComparisonWinner: Equatable, Sendable {
    case first
    case second
    case tie
}

/// カテゴリ別の比較結果
struct CategoryComparisonItem: Identifiable, Sendable {
    let category: ScoreCategory
    let firstScore: Int
    let secondScore: Int
    let winner: ComparisonWinner

    var id: ScoreCategory { category }
    var difference: Int { abs(firstScore - secondScore) }
}

/// 2つの街の総合比較結果
struct TownComparisonSummary: Sendable {
    let first: TownScoringResult
    let second: TownScoringResult
    let overallWinner: ComparisonWinner
    let scoreDifference: Int
    let categoryItems: [CategoryComparisonItem]

    static func compare(first: TownScoringResult, second: TownScoringResult) -> TownComparisonSummary {
        let overallWinner: ComparisonWinner
        if first.totalScore > second.totalScore {
            overallWinner = .first
        } else if second.totalScore > first.totalScore {
            overallWinner = .second
        } else {
            overallWinner = .tie
        }

        let items = ScoreCategory.allCases.map { category in
            let s1 = first.score(for: category)
            let s2 = second.score(for: category)
            let winner: ComparisonWinner
            if s1 > s2 {
                winner = .first
            } else if s2 > s1 {
                winner = .second
            } else {
                winner = .tie
            }
            return CategoryComparisonItem(
                category: category,
                firstScore: s1,
                secondScore: s2,
                winner: winner
            )
        }

        return TownComparisonSummary(
            first: first,
            second: second,
            overallWinner: overallWinner,
            scoreDifference: abs(first.totalScore - second.totalScore),
            categoryItems: items
        )
    }
}

/// 2つの街の対決・比較画面
struct TownComparisonView: View {
    @Query(sort: \TownScoreRecord.createdAt, order: .reverse) private var records: [TownScoreRecord]

    @State private var storeService = StoreService.shared
    @State private var firstRecordID: UUID?
    @State private var secondRecordID: UUID?
    @State private var isComparisonUnlocked = false
    @State private var showRewardAlert = false
    @State private var showProUpgradeSheet = false
    @State private var errorMessage: String?
    @State private var renderedComparisonImage: Image?

    private var selectedFirst: TownScoreRecord? {
        records.first(where: { $0.id == firstRecordID }) ?? records.first
    }

    private var selectedSecond: TownScoreRecord? {
        if let secondRecordID, let match = records.first(where: { $0.id == secondRecordID }) {
            return match
        }
        return records.count >= 2 ? records[1] : nil
    }

    private var comparisonSummary: TownComparisonSummary? {
        guard let first = selectedFirst, let second = selectedSecond, first.id != second.id else {
            return nil
        }
        return TownComparisonSummary.compare(
            first: first.toScoringResult(),
            second: second.toScoringResult()
        )
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if records.count < 2 {
                    ContentUnavailableView(
                        "comparison.empty.title",
                        systemImage: "arrow.left.arrow.right.circle",
                        description: Text("comparison.empty.description")
                    )
                    .frame(maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(spacing: 16) {
                            selectionCard

                            if let summary = comparisonSummary {
                                if isComparisonUnlocked || storeService.isProUnlocked {
                                    winnerBanner(summary: summary)
                                    radarComparisonCard(summary: summary)
                                    breakdownComparisonCard(summary: summary)
                                    comparisonShareButton(summary: summary)
                                    AffiliateTipCardView(
                                        primaryTopic: .movingEssentials,
                                        secondaryTopics: [.homeSecurity, .disasterStandard]
                                    )
                                } else {
                                    lockedComparisonCard
                                }
                            } else {
                                Text("comparison.select_different")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .padding()
                            }
                        }
                        .padding()
                    }
                    .background(Color(.systemGroupedBackground))
                }

                Spacer().frame(height: 16)
                AdBannerContainerView()
            }
            .navigationTitle("tab.comparison")
            .onAppear {
                if firstRecordID == nil { firstRecordID = records.first?.id }
                if secondRecordID == nil, records.count >= 2 { secondRecordID = records[1].id }
                refreshComparisonShareImage()
            }
            .onChange(of: firstRecordID) { _, _ in
                refreshComparisonShareImage()
            }
            .onChange(of: secondRecordID) { _, _ in
                refreshComparisonShareImage()
            }
            .onChange(of: isComparisonUnlocked) { _, unlocked in
                if unlocked {
                    refreshComparisonShareImage()
                }
            }
            .alert("comparison.unlock_title", isPresented: $showRewardAlert) {
                Button("reward.watch_ad") {
                    Task {
                        let unlocked = await AdMobService.shared.presentRewardedAd()
                        if unlocked {
                            isComparisonUnlocked = true
                        } else {
                            errorMessage = String(localized: "reward.ad_not_ready")
                        }
                    }
                }
                Button("common.cancel", role: .cancel) {}
            } message: {
                Text("comparison.unlock_message")
            }
            .alert("common.error_title", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("common.ok", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .sheet(isPresented: $showProUpgradeSheet) {
                ProUpgradeSheetView()
            }
        }
    }

    private var selectionCard: some View {
        VStack(spacing: 12) {
            HStack {
                Circle().fill(Color.accentColor).frame(width: 10, height: 10)
                Text("comparison.town_a")
                    .font(.subheadline.bold())
                Spacer()
                Picker("comparison.town_a", selection: Binding(
                    get: { selectedFirst?.id ?? UUID() },
                    set: { firstRecordID = $0 }
                )) {
                    ForEach(records) { record in
                        Text("\(record.displayAreaName) (\(record.totalScore))").tag(record.id)
                    }
                }
            }

            Divider()

            HStack {
                Circle().fill(Color.orange).frame(width: 10, height: 10)
                Text("comparison.town_b")
                    .font(.subheadline.bold())
                Spacer()
                Picker("comparison.town_b", selection: Binding(
                    get: { selectedSecond?.id ?? UUID() },
                    set: { secondRecordID = $0 }
                )) {
                    ForEach(records) { record in
                        Text("\(record.displayAreaName) (\(record.totalScore))").tag(record.id)
                    }
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var lockedComparisonCard: some View {
        VStack(spacing: 14) {
            Image(systemName: "lock.open.display")
                .font(.system(size: 40))
                .foregroundStyle(.tint)
            Text("comparison.locked.title")
                .font(.headline)
            Text("comparison.locked.desc")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button {
                showRewardAlert = true
            } label: {
                Label("comparison.unlock_button", systemImage: "play.rectangle.fill")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)

            Button {
                showProUpgradeSheet = true
            } label: {
                Label("comparison.pro_upgrade_button", systemImage: "crown.fill")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.bordered)
        }
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func winnerBanner(summary: TownComparisonSummary) -> some View {
        VStack(spacing: 6) {
            switch summary.overallWinner {
            case .first:
                Text(String(format: String(localized: "comparison.winner_format"), summary.first.displayAreaName, summary.scoreDifference))
                    .font(.headline)
                    .foregroundStyle(.tint)
            case .second:
                Text(String(format: String(localized: "comparison.winner_format"), summary.second.displayAreaName, summary.scoreDifference))
                    .font(.headline)
                    .foregroundStyle(.orange)
            case .tie:
                Text("comparison.winner_tie")
                    .font(.headline)
            }

            HStack(spacing: 16) {
                Text("\(summary.first.displayAreaName): \(summary.first.totalScore)")
                    .font(.caption.bold())
                    .foregroundStyle(.tint)
                Text("vs")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                Text("\(summary.second.displayAreaName): \(summary.second.totalScore)")
                    .font(.caption.bold())
                    .foregroundStyle(.orange)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func radarComparisonCard(summary: TownComparisonSummary) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("comparison.radar_title")
                .font(.headline)

            RadarChartView(
                details: summary.first.categoryDetails,
                accentColor: .accentColor,
                secondaryDetails: summary.second.categoryDetails,
                secondaryColor: .orange
            )
            .frame(height: 260)
            .frame(maxWidth: .infinity)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private func breakdownComparisonCard(summary: TownComparisonSummary) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("comparison.breakdown_title")
                .font(.headline)

            ForEach(summary.categoryItems) { item in
                HStack {
                    Label(item.category.localizedShortTitle, systemImage: item.category.symbolName)
                        .font(.subheadline.bold())
                        .frame(width: 96, alignment: .leading)

                    Text("\(item.firstScore)")
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(item.winner == .first ? Color.accentColor : .primary)
                        .frame(width: 32)

                    Spacer()

                    winnerBadge(for: item.winner)

                    Spacer()

                    Text("\(item.secondScore)")
                        .font(.subheadline.bold().monospacedDigit())
                        .foregroundStyle(item.winner == .second ? Color.orange : .primary)
                        .frame(width: 32)
                }
                if item.category != summary.categoryItems.last?.category {
                    Divider()
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    @ViewBuilder
    private func winnerBadge(for winner: ComparisonWinner) -> some View {
        switch winner {
        case .first:
            Text("comparison.badge.a_win")
                .font(.caption2.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.accentColor.opacity(0.15), in: Capsule())
        case .second:
            Text("comparison.badge.b_win")
                .font(.caption2.bold())
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.orange.opacity(0.18), in: Capsule())
        case .tie:
            Text("comparison.badge.tie")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func comparisonShareButton(summary: TownComparisonSummary) -> some View {
        if let renderedComparisonImage {
            ShareLink(
                item: renderedComparisonImage,
                message: Text(
                    AppStoreLinkHelper.comparisonShareMessage(
                        firstArea: summary.first.displayAreaName,
                        firstScore: summary.first.totalScore,
                        secondArea: summary.second.displayAreaName,
                        secondScore: summary.second.totalScore
                    )
                ),
                preview: SharePreview(
                    String(
                        format: String(localized: "share.comparison.preview_title"),
                        summary.first.displayAreaName,
                        summary.second.displayAreaName
                    ),
                    image: renderedComparisonImage
                )
            ) {
                Label("comparison.share_image", systemImage: "square.and.arrow.up")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
        }
    }

    @MainActor
    private func refreshComparisonShareImage() {
        guard let summary = comparisonSummary else {
            renderedComparisonImage = nil
            return
        }
        let card = ShareComparisonCardView(summary: summary)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        if let uiImage = renderer.uiImage {
            renderedComparisonImage = Image(uiImage: uiImage)
        }
    }
}
