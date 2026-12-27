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
    @State private var storeService = StoreService.shared
    @State private var isSaved = false
    @State private var renderedShareImage: Image?
    @State private var hasRequestedReviewThisAppear = false
    @State private var isAIDiagnosisUnlocked = false
    @State private var showAIDiagnosisRewardAlert = false
    @State private var showProUpgradeSheet = false
    @State private var rewardErrorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    headerCard
                    LookAroundCardView(coordinate: result.coordinate)
                    radarCard
                    categoryBreakdownCard
                    aiDiagnosisCard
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
            .safeAreaInset(edge: .bottom) {
                if !storeService.isProUnlocked {
                    VStack(spacing: 0) {
                        Spacer().frame(height: 16)
                        AdBannerContainerView()
                    }
                    .background(Color(.systemGroupedBackground))
                }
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
            .sheet(isPresented: $showProUpgradeSheet) {
                ProUpgradeSheetView()
            }
            .alert("result.ai_unlock_title", isPresented: $showAIDiagnosisRewardAlert) {
                Button("reward.watch_ad") {
                    Task {
                        let unlocked = await AdMobService.shared.presentRewardedAd()
                        if unlocked {
                            isAIDiagnosisUnlocked = true
                        } else {
                            rewardErrorMessage = String(localized: "reward.ad_not_ready")
                        }
                    }
                }
                Button("pro.alert_upgrade_button") {
                    showProUpgradeSheet = true
                }
                Button("common.cancel", role: .cancel) {}
            } message: {
                Text("result.ai_unlock_message")
            }
            .alert("common.error_title", isPresented: Binding(
                get: { rewardErrorMessage != nil },
                set: { if !$0 { rewardErrorMessage = nil } }
            )) {
                Button("common.ok", role: .cancel) { rewardErrorMessage = nil }
            } message: {
                Text(rewardErrorMessage ?? "")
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

                Text(String(format: String(localized: "score.deviation_format"), result.estimatedDeviationValue))
                    .font(.subheadline.bold())
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.15), in: Capsule())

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

    private var aiDiagnosisCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("result.ai_title", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(.indigo)
                Spacer()
                if isAIDiagnosisUnlocked || storeService.isProUnlocked {
                    Text("result.ai_unlocked_badge")
                        .font(.caption2.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.indigo.opacity(0.15), in: Capsule())
                }
            }

            if isAIDiagnosisUnlocked || storeService.isProUnlocked {
                Text(aiDiagnosisReportText)
                    .font(.caption)
                    .foregroundStyle(.primary)
                    .lineSpacing(4)
            } else {
                Text("result.ai_locked_desc")
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Button {
                    showAIDiagnosisRewardAlert = true
                } label: {
                    Label("result.ai_unlock_button", systemImage: "play.rectangle.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.borderedProminent)
                .tint(.indigo)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var aiDiagnosisReportText: String {
        let sorted = result.categoryDetails.sorted { $0.score > $1.score }
        let top = sorted.first
        let weakest = sorted.last
        let strengthTitle = top?.category.localizedTitle ?? ""
        let weakTitle = weakest?.category.localizedTitle ?? ""
        let riskNote: String
        if result.hazardSummary.hasFloodRisk || result.hazardSummary.hasLandslideRisk || result.hazardSummary.hasTsunamiRisk {
            riskNote = String(localized: "result.ai_hazard_caution")
        } else {
            riskNote = String(localized: "result.ai_hazard_safe")
        }
        return String(
            format: String(localized: "result.ai_report_format"),
            result.displayAreaName,
            result.estimatedDeviationValue,
            strengthTitle,
            weakTitle,
            riskNote
        )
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
