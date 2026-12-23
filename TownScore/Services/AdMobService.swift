import Foundation
import UIKit
import Observation
import AppTrackingTransparency
import GoogleMobileAds

/// インタースティシャル広告の頻度キャップ制御（2〜3回に1回 & 最低3分間隔）
struct AdFrequencyPolicy: Sendable {
    let minIntervalSeconds: TimeInterval
    let showEveryNScores: Int
    private(set) var scoreCountSinceLastAd: Int = 0
    private(set) var lastShownDate: Date?

    init(minIntervalSeconds: TimeInterval = 180, showEveryNScores: Int = 3) {
        self.minIntervalSeconds = minIntervalSeconds
        self.showEveryNScores = max(1, showEveryNScores)
    }

    mutating func shouldShowInterstitial(at now: Date = Date()) -> Bool {
        scoreCountSinceLastAd += 1
        guard scoreCountSinceLastAd >= showEveryNScores else {
            return false
        }
        if let lastShownDate, now.timeIntervalSince(lastShownDate) < minIntervalSeconds {
            return false
        }
        scoreCountSinceLastAd = 0
        lastShownDate = now
        return true
    }
}

/// Google AdMob（バナー・インタースティシャル・リワード）および ATT を管理するサービス
@MainActor
@Observable
final class AdMobService: NSObject {
    static let shared = AdMobService()

    private var interstitialAd: InterstitialAd?
    private var rewardedAd: RewardedAd?
    private var rewardedContinuation: CheckedContinuation<Bool, Never>?
    private var didEarnReward = false
    private var frequencyPolicy = AdFrequencyPolicy()
    private var isStarted = false

    private let dailyCountKey = "townscore.daily_score_count"
    private let dailyDateKey = "townscore.daily_score_date"
    private let freeDailyLimit = 3

    var isRewardedAdReady: Bool { rewardedAd != nil }

    /// 今日の無料採点枠が残っているか（Pro プラン購入済みなら常に無制限）
    func hasFreeScoringQuota(now: Date = Date()) -> Bool {
        if StoreService.shared.isProUnlocked {
            return true
        }
        return currentDailyCount(now: now) < freeDailyLimit
    }

    /// 今日の採点回数を1増やす
    func incrementDailyScoreCount(now: Date = Date()) {
        let count = currentDailyCount(now: now) + 1
        let dayKey = Self.dayString(from: now)
        UserDefaults.standard.set(dayKey, forKey: dailyDateKey)
        UserDefaults.standard.set(count, forKey: dailyCountKey)
    }

    func currentDailyCount(now: Date = Date()) -> Int {
        let today = Self.dayString(from: now)
        let savedDay = UserDefaults.standard.string(forKey: dailyDateKey)
        if savedDay != today {
            UserDefaults.standard.set(today, forKey: dailyDateKey)
            UserDefaults.standard.set(0, forKey: dailyCountKey)
            return 0
        }
        return UserDefaults.standard.integer(forKey: dailyCountKey)
    }

    private static func dayString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }

    /// MobileAds SDK 初期化と事前ロード
    func startIfNeeded() {
        guard !isStarted else { return }
        isStarted = true
        MobileAds.shared.start { _ in
            Task { @MainActor in
                await self.loadInterstitial()
                await self.loadRewarded()
            }
        }
    }

    /// ATT ダイアログを適切なタイミング（オンボーディング完了後等）で表示
    func requestTrackingAuthorizationIfNeeded() async {
        let status = ATTrackingManager.trackingAuthorizationStatus
        if status == .notDetermined {
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }
        startIfNeeded()
    }

    func loadInterstitial() async {
        do {
            interstitialAd = try await InterstitialAd.load(
                with: AdMobConfiguration.interstitialUnitID,
                request: Request()
            )
        } catch {
            AppLogger.ads.warning("インタースティシャル広告のロードに失敗しました: \(error.localizedDescription, privacy: .public)")
        }
    }

    func loadRewarded() async {
        do {
            rewardedAd = try await RewardedAd.load(
                with: AdMobConfiguration.rewardedUnitID,
                request: Request()
            )
        } catch {
            AppLogger.ads.warning("リワード広告のロードに失敗しました: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// 頻度キャップを満たす場合のみインタースティシャル広告を表示（Pro プラン購入済みなら非表示）
    func presentInterstitialIfEligible() {
        guard !StoreService.shared.isProUnlocked else { return }
        guard frequencyPolicy.shouldShowInterstitial() else { return }
        guard let ad = interstitialAd,
              let rootVC = Self.topViewController() else {
            Task { await loadInterstitial() }
            return
        }
        ad.present(from: rootVC)
        interstitialAd = nil
        Task { await loadInterstitial() }
    }

    /// リワード広告を再生し、視聴完了時に true を返す
    func presentRewardedAd() async -> Bool {
        guard let ad = rewardedAd,
              let rootVC = Self.topViewController() else {
            await loadRewarded()
            return false
        }

        // 前回の未完了継続があれば安全にキャンセル扱い
        rewardedContinuation?.resume(returning: false)
        rewardedContinuation = nil
        didEarnReward = false
        ad.fullScreenContentDelegate = self

        return await withCheckedContinuation { continuation in
            self.rewardedContinuation = continuation
            ad.present(from: rootVC) { [weak self] in
                Task { @MainActor in
                    self?.didEarnReward = true
                }
            }
            self.rewardedAd = nil
        }
    }

    private static func topViewController() -> UIViewController? {
        UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap { $0.windows }
            .first(where: { $0.isKeyWindow })?
            .rootViewController
    }
}

// MARK: - FullScreenContentDelegate
extension AdMobService: FullScreenContentDelegate {
    nonisolated func adDidDismissFullScreenContent(_ ad: FullScreenPresentingAd) {
        Task { @MainActor in
            let earned = self.didEarnReward
            self.rewardedContinuation?.resume(returning: earned)
            self.rewardedContinuation = nil
            self.didEarnReward = false
            await self.loadRewarded()
        }
    }

    nonisolated func ad(_ ad: FullScreenPresentingAd, didFailToPresentFullScreenContentWithError error: Error) {
        Task { @MainActor in
            AppLogger.ads.error("リワード広告の表示に失敗しました: \(error.localizedDescription, privacy: .public)")
            self.rewardedContinuation?.resume(returning: false)
            self.rewardedContinuation = nil
            self.didEarnReward = false
            await self.loadRewarded()
        }
    }
}
