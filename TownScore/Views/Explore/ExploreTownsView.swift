import SwiftUI
import CoreLocation

/// 全国・人気駅ランキング ＆ 街ガチャ画面
struct ExploreTownsView: View {
    @State private var selectedRegion: TownRegionFilter = .all
    @State private var lastGachaTown: PresetTown?
    @State private var isScoring = false
    @State private var scoringResult: TownScoringResult?
    @State private var errorMessage: String?

    @State private var storeService = StoreService.shared
    @State private var isRankingUnlocked = false
    @State private var showRankingUnlockAlert = false
    @State private var showProUpgradeSheet = false

    private let scoringEngine = TownScoringEngine()
    private let freeVisibleRankCount = 5

    private var filteredTowns: [PresetTown] {
        TownPresetCatalog.towns(for: selectedRegion)
    }

    private var hasFullRankingAccess: Bool {
        isRankingUnlocked || storeService.isProUnlocked
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(spacing: 16) {
                        gachaCard
                        regionFilterBar
                        rankingSection
                    }
                    .padding()
                }
                .background(Color(.systemGroupedBackground))

                Spacer().frame(height: 16)
                AdBannerContainerView()
            }
            .navigationTitle("tab.explore")
            .overlay {
                if isScoring {
                    ZStack {
                        Color.black.opacity(0.35).ignoresSafeArea()
                        VStack(spacing: 12) {
                            ProgressView().controlSize(.large)
                            Text("home.scoring_in_progress")
                                .font(.headline)
                        }
                        .padding(24)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
                    }
                }
            }
            .sheet(item: $scoringResult) { result in
                ScoreResultModalView(result: result) {}
            }
            .sheet(isPresented: $showProUpgradeSheet) {
                ProUpgradeSheetView()
            }
            .alert("explore.ranking_unlock_title", isPresented: $showRankingUnlockAlert) {
                Button("reward.watch_ad") {
                    Task {
                        let unlocked = await AdMobService.shared.presentRewardedAd()
                        if unlocked {
                            isRankingUnlocked = true
                        } else {
                            errorMessage = String(localized: "reward.ad_not_ready")
                        }
                    }
                }
                Button("pro.alert_upgrade_button") {
                    showProUpgradeSheet = true
                }
                Button("common.cancel", role: .cancel) {}
            } message: {
                Text("explore.ranking_unlock_message")
            }
            .alert("common.error_title", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("common.ok", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
        }
    }

    private var gachaCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("explore.gacha.title", systemImage: "dice.fill")
                    .font(.headline)
                    .foregroundStyle(.white)
                Spacer()
                Text("explore.gacha.badge")
                    .font(.caption2.bold())
                    .foregroundStyle(.indigo)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(.white, in: Capsule())
            }

            Text("explore.gacha.desc")
                .font(.caption)
                .foregroundStyle(.white.opacity(0.9))

            if let lastGachaTown {
                Text(String(format: String(localized: "explore.gacha.last_format"), lastGachaTown.areaName))
                    .font(.caption2.bold())
                    .foregroundStyle(.yellow)
            }

            Button {
                let picked = TownPresetCatalog.randomTown(for: selectedRegion, excludingID: lastGachaTown?.id)
                lastGachaTown = picked
                Task {
                    await scorePresetTown(picked)
                }
            } label: {
                Label("explore.gacha.button", systemImage: "sparkles")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 10)
            }
            .buttonStyle(.borderedProminent)
            .tint(.white)
            .foregroundStyle(.indigo)
            .disabled(isScoring)
        }
        .padding(18)
        .background(
            LinearGradient(
                colors: [Color.indigo, Color.blue],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 18)
        )
    }

    private var regionFilterBar: some View {
        Picker("explore.region_picker", selection: $selectedRegion) {
            ForEach(TownRegionFilter.allCases) { region in
                Text(region.localizedTitle).tag(region)
            }
        }
        .pickerStyle(.segmented)
    }

    private var rankingSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("explore.ranking.title")
                .font(.headline)

            let visibleTowns = hasFullRankingAccess
                ? filteredTowns
                : Array(filteredTowns.prefix(freeVisibleRankCount))

            ForEach(visibleTowns) { town in
                Button {
                    Task {
                        await scorePresetTown(town)
                    }
                } label: {
                    HStack(spacing: 12) {
                        Text("#\(town.popularityRank)")
                            .font(.headline.bold().monospacedDigit())
                            .foregroundStyle(town.popularityRank <= 3 ? .orange : .secondary)
                            .frame(width: 36)

                        VStack(alignment: .leading, spacing: 3) {
                            Text(town.areaName)
                                .font(.subheadline.bold())
                                .foregroundStyle(.primary)
                            Text(town.subtitle)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
                }
                .buttonStyle(.plain)
                .disabled(isScoring)
            }

            if !hasFullRankingAccess && filteredTowns.count > freeVisibleRankCount {
                VStack(spacing: 10) {
                    Text("explore.ranking_locked_desc")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)

                    Button {
                        showRankingUnlockAlert = true
                    } label: {
                        Label("explore.ranking_unlock_button", systemImage: "play.rectangle.fill")
                            .font(.subheadline.bold())
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(16)
                .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14))
            }
        }
    }

    private func scorePresetTown(_ town: PresetTown) async {
        isScoring = true
        defer { isScoring = false }

        let result = await scoringEngine.scoreTown(
            at: town.coordinate,
            displayAreaName: town.areaName
        )
        AdMobService.shared.incrementDailyScoreCount()
        AdMobService.shared.presentInterstitialIfEligible()
        scoringResult = result
    }
}
