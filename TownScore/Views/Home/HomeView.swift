import SwiftUI
import MapKit
import SwiftData

/// 街を採点するホーム画面
struct HomeView: View {
    @Environment(\.modelContext) private var modelContext

    @State private var searchText: String = ""
    @State private var targetCoordinate = CLLocationCoordinate2D(latitude: 35.6812, longitude: 139.7671)
    @State private var targetAreaName: String = String(localized: "home.default_area")
    @State private var selectedHazard: HazardType = .flood
    @State private var showEvacuationSites = false
    @State private var evacuationSites: [EvacuationSite] = []

    @State private var isScoring = false
    @State private var scoringResult: TownScoringResult?
    @State private var errorMessage: String?
    @State private var showRewardPrompt = false
    @State private var pendingAction: (() async -> Void)?
    @State private var showSettingsSheet = false
    @State private var showProUpgradeSheet = false

    @State private var locationService = LocationService()
    private let scoringEngine = TownScoringEngine()
    private let evacuationService = EvacuationSiteService()

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchControlBar
                mapSection
                attributionBar
                    .padding(.bottom, 16) // バナー広告誤タップ防止のため16pt以上の余白を確保
                AdBannerContainerView()
            }
            .navigationTitle("app.title")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettingsSheet = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel(Text("settings.title"))
                }
            }
            .overlay {
                if isScoring {
                    scoringProgressOverlay
                }
            }
            .sheet(item: $scoringResult) { result in
                ScoreResultModalView(result: result) {
                    if selectedHazard == .none {
                        selectedHazard = .flood
                    }
                }
            }
            .sheet(isPresented: $showSettingsSheet) {
                SettingsSheetView()
            }
            .sheet(isPresented: $showProUpgradeSheet) {
                ProUpgradeSheetView()
            }
            .alert("common.error_title", isPresented: Binding(
                get: { errorMessage != nil },
                set: { if !$0 { errorMessage = nil } }
            )) {
                Button("common.ok", role: .cancel) { errorMessage = nil }
            } message: {
                Text(errorMessage ?? "")
            }
            .alert("reward.limit_title", isPresented: $showRewardPrompt) {
                Button("reward.watch_ad") {
                    Task {
                        let unlocked = await AdMobService.shared.presentRewardedAd()
                        if unlocked, let action = pendingAction {
                            await action()
                        } else if !unlocked {
                            errorMessage = String(localized: "reward.ad_not_ready")
                        }
                        pendingAction = nil
                    }
                }
                Button("pro.alert_upgrade_button") {
                    pendingAction = nil
                    showProUpgradeSheet = true
                }
                Button("common.cancel", role: .cancel) {
                    pendingAction = nil
                }
            } message: {
                Text("reward.limit_message")
            }
        }
    }

    private var searchControlBar: some View {
        VStack(spacing: 10) {
            HStack(spacing: 8) {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundStyle(.secondary)
                    TextField("home.search_placeholder", text: $searchText)
                        .submitLabel(.search)
                        .onSubmit {
                            triggerSearchAndScore()
                        }
                    if !searchText.isEmpty {
                        Button {
                            searchText = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 10))

                Button {
                    triggerSearchAndScore()
                } label: {
                    Text("home.score_button")
                        .font(.subheadline.bold())
                }
                .buttonStyle(.borderedProminent)
                .disabled(searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isScoring)
            }

            HStack(spacing: 8) {
                Button {
                    triggerCurrentLocationScore()
                } label: {
                    Label("home.score_current_location", systemImage: "location.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.bordered)
                .disabled(isScoring)

                Button {
                    triggerRandomGachaScore()
                } label: {
                    Label("home.gacha_button", systemImage: "dice.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.bordered)
                .tint(.indigo)
                .disabled(isScoring)
            }

            Picker("home.hazard_picker", selection: $selectedHazard) {
                ForEach(HazardType.allCases) { type in
                    Text(type.localizedTitle).tag(type)
                }
            }
            .pickerStyle(.segmented)

            Toggle(isOn: $showEvacuationSites) {
                Label("home.show_evacuation_sites", systemImage: "figure.run.circle.fill")
                    .font(.caption.bold())
            }
            .onChange(of: showEvacuationSites) { _, newValue in
                if newValue {
                    Task { await refreshEvacuationSites() }
                }
            }
        }
        .padding(.horizontal)
        .padding(.vertical, 10)
        .background(Color(.systemBackground))
    }

    private var mapSection: some View {
        HazardMapView(
            centerCoordinate: targetCoordinate,
            selectedHazard: selectedHazard,
            areaTitle: targetAreaName,
            evacuationSites: evacuationSites,
            showEvacuationSites: showEvacuationSites,
            onTapCoordinate: { coordinate in
                guard !isScoring else { return }
                triggerCoordinateScore(coordinate: coordinate)
            }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {
            Text("home.map_tap_hint")
                .font(.caption2.bold())
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.ultraThinMaterial, in: Capsule())
                .padding(.top, 8)
                .allowsHitTesting(false)
        }
    }

    private var attributionBar: some View {
        HStack {
            Image(systemName: "info.circle")
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text("attribution.map_short")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(2)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 6)
        .background(Color(.secondarySystemBackground).opacity(0.7))
    }

    private var scoringProgressOverlay: some View {
        ZStack {
            Color.black.opacity(0.35)
                .ignoresSafeArea()
            VStack(spacing: 14) {
                ProgressView()
                    .controlSize(.large)
                Text("home.scoring_in_progress")
                    .font(.headline)
                Text("home.scoring_subtext")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .padding(24)
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18))
        }
    }

    // MARK: - 採点実行フロー

    private func triggerSearchAndScore() {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else { return }
        executeWithQuotaCheck {
            await performSearchAndScore(query: query)
        }
    }

    private func triggerCurrentLocationScore() {
        executeWithQuotaCheck {
            await performCurrentLocationScore()
        }
    }

    private func triggerRandomGachaScore() {
        let picked = TownPresetCatalog.randomTown()
        executeWithQuotaCheck {
            await performPresetTownScore(picked)
        }
    }

    private func triggerCoordinateScore(coordinate: CLLocationCoordinate2D) {
        executeWithQuotaCheck {
            await performCoordinateScore(coordinate: coordinate)
        }
    }

    private func executeWithQuotaCheck(_ action: @escaping () async -> Void) {
        if AdMobService.shared.hasFreeScoringQuota() {
            Task { await action() }
        } else {
            pendingAction = action
            showRewardPrompt = true
        }
    }

    private func performSearchAndScore(query: String) async {
        isScoring = true
        defer { isScoring = false }

        do {
            let found = try await locationService.searchLocation(query: query)
            targetCoordinate = found.coordinate
            targetAreaName = found.displayName

            let result = await scoringEngine.scoreTown(
                at: found.coordinate,
                displayAreaName: found.displayName
            )
            if showEvacuationSites {
                await refreshEvacuationSites()
            }
            AdMobService.shared.incrementDailyScoreCount()
            AdMobService.shared.presentInterstitialIfEligible()
            scoringResult = result
        } catch {
            AppLogger.location.error("検索採点エラー: \(error.localizedDescription, privacy: .public)")
            errorMessage = error.localizedDescription
        }
    }

    private func performCurrentLocationScore() async {
        isScoring = true
        defer { isScoring = false }

        do {
            let coord = try await locationService.fetchCurrentLocation()
            targetCoordinate = coord
            let areaName = await locationService.abstractAreaName(for: coord)
            targetAreaName = areaName

            let result = await scoringEngine.scoreTown(
                at: coord,
                displayAreaName: areaName
            )
            if showEvacuationSites {
                await refreshEvacuationSites()
            }
            AdMobService.shared.incrementDailyScoreCount()
            AdMobService.shared.presentInterstitialIfEligible()
            scoringResult = result
        } catch {
            AppLogger.location.error("現在地採点エラー: \(error.localizedDescription, privacy: .public)")
            errorMessage = error.localizedDescription
        }
    }

    private func performCoordinateScore(coordinate: CLLocationCoordinate2D) async {
        isScoring = true
        defer { isScoring = false }

        targetCoordinate = coordinate
        let areaName = await locationService.abstractAreaName(for: coordinate)
        targetAreaName = areaName

        let result = await scoringEngine.scoreTown(
            at: coordinate,
            displayAreaName: areaName
        )
        if showEvacuationSites {
            await refreshEvacuationSites()
        }
        AdMobService.shared.incrementDailyScoreCount()
        AdMobService.shared.presentInterstitialIfEligible()
        scoringResult = result
    }

    private func performPresetTownScore(_ town: PresetTown) async {
        isScoring = true
        defer { isScoring = false }

        targetCoordinate = town.coordinate
        targetAreaName = town.areaName

        let result = await scoringEngine.scoreTown(
            at: town.coordinate,
            displayAreaName: town.areaName
        )
        if showEvacuationSites {
            await refreshEvacuationSites()
        }
        AdMobService.shared.incrementDailyScoreCount()
        AdMobService.shared.presentInterstitialIfEligible()
        scoringResult = result
    }

    private func refreshEvacuationSites() async {
        evacuationSites = await evacuationService.fetchNearbySites(around: targetCoordinate)
    }
}
