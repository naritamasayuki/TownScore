import SwiftUI
import SwiftData
import StoreKit

/// 採点結果を表示するモーダル画面
struct ScoreResultModalView: View {
    let result: TownScoringResult
    let onShowHazardMap: () -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Environment(\.requestReview) private var requestReview

    @AppStorage("townscore_result_view_count") private var resultViewCount = 0
    @State private var isSaved = false
    @State private var renderedShareImage: Image?
    @State private var hasRequestedReviewThisAppear = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    headerCard
                    radarCard
                    categoryBreakdownCard
                    InspectionMemoSectionView(result: result)
                    AffiliateTipCardView(
                        hasHazardRisk: result.hazardSummary.hasFloodRisk
                            || result.hazardSummary.hasLandslideRisk
                            || result.hazardSummary.hasTsunamiRisk,
                        secondaryTopics: [.movingEssentials, .homeSecurity]
                    )
                    actionButtons
                    disclaimerFooter
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("result.nav_title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("common.close") {
                        dismiss()
                    }
                }
            }
            .onAppear {
                prepareShareImage()
                checkIfAlreadySaved()
                requestReviewIfAppropriate()
            }
        }
    }

    private var headerCard: some View {
        VStack(spacing: 10) {
            Text(result.displayAreaName)
                .font(.title3.bold())
                .multilineTextAlignment(.center)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(result.totalScore)")
                    .font(.system(size: 56, weight: .heavy, design: .rounded))
                    .foregroundStyle(.tint)
                Text("score.unit_points_out_of_100")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 10) {
                Text(result.rank.localizedBadgeText)
                    .font(.subheadline.bold())
                    .padding(.horizontal, 12)
                    .padding(.vertical, 4)
                    .background(Color.accentColor.opacity(0.15), in: Capsule())

                if let elevation = result.hazardSummary.elevationMeters {
                    Label(
                        String(format: String(localized: "result.elevation_format"), elevation),
                        systemImage: "mountain.2.fill"
                    )
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
                }
            }

            Text(result.nickname)
                .font(.headline)
                .foregroundStyle(.primary)
                .multilineTextAlignment(.center)
                .padding(.top, 4)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var radarCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("result.radar_title")
                .font(.headline)
            RadarChartView(details: result.categoryDetails, accentColor: .accentColor)
                .frame(height: 250)
                .frame(maxWidth: .infinity)
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var categoryBreakdownCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("result.breakdown_title")
                .font(.headline)

            ForEach(result.categoryDetails, id: \.category) { detail in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Label(detail.category.localizedTitle, systemImage: detail.category.symbolName)
                            .font(.subheadline.bold())
                            .foregroundStyle(detail.category.tintColor)
                        Spacer()
                        Text("\(detail.score) / \(ScoreCategory.maxScorePerCategory)")
                            .font(.subheadline.bold().monospacedDigit())
                    }

                    ProgressView(
                        value: Double(detail.score),
                        total: Double(ScoreCategory.maxScorePerCategory)
                    )
                    .tint(detail.category.tintColor)

                    Text(detail.comment)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if detail.category != result.categoryDetails.last?.category {
                    Divider()
                }
            }
        }
        .padding(16)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var actionButtons: some View {
        VStack(spacing: 12) {
            if let renderedShareImage {
                ShareLink(
                    item: renderedShareImage,
                    message: Text(AppStoreLinkHelper.scoreShareMessage(areaName: result.displayAreaName, totalScore: result.totalScore)),
                    preview: SharePreview(
                        String(format: String(localized: "share.preview_title"), result.displayAreaName, result.totalScore),
                        image: renderedShareImage
                    )
                ) {
                    Label("result.share_image", systemImage: "square.and.arrow.up")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                }
                .buttonStyle(.borderedProminent)
            }

            HStack(spacing: 12) {
                Button {
                    saveRecord()
                } label: {
                    Label(
                        isSaved ? "result.saved" : "result.save_history",
                        systemImage: isSaved ? "bookmark.fill" : "bookmark"
                    )
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
                .disabled(isSaved)

                Button {
                    dismiss()
                    onShowHazardMap()
                } label: {
                    Label("result.view_hazard_map", systemImage: "map.fill")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var disclaimerFooter: some View {
        Text("disclaimer.short")
            .font(.caption2)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.center)
            .padding(.top, 4)
    }

    @MainActor
    private func prepareShareImage() {
        let card = ShareScoreCardView(result: result)
        let renderer = ImageRenderer(content: card)
        renderer.scale = 3.0
        if let uiImage = renderer.uiImage {
            renderedShareImage = Image(uiImage: uiImage)
        }
    }

    private func checkIfAlreadySaved() {
        let targetID = result.id
        let descriptor = FetchDescriptor<TownScoreRecord>(
            predicate: #Predicate { $0.id == targetID }
        )
        let count = (try? modelContext.fetchCount(descriptor)) ?? 0
        isSaved = count > 0
    }

    private func saveRecord() {
        guard !isSaved else { return }
        let record = TownScoreRecord(from: result)
        modelContext.insert(record)
        do {
            try modelContext.save()
            isSaved = true
        } catch {
            AppLogger.storage.error("採点履歴の保存に失敗しました: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func requestReviewIfAppropriate() {
        guard !hasRequestedReviewThisAppear else { return }
        hasRequestedReviewThisAppear = true
        resultViewCount += 1
        // 初回は操作に慣れていないため、2回目・6回目の採点結果表示時にレビューを促す
        guard resultViewCount == 2 || resultViewCount == 6 else { return }
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(1.2))
            requestReview()
        }
    }
}
