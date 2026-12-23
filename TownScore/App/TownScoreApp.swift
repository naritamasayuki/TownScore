import SwiftUI
import SwiftData

/// アプリケーションエントリーポイント
@main
struct TownScoreApp: App {
    @AppStorage("townscore.has_completed_onboarding") private var hasCompletedOnboarding = false

    var body: some Scene {
        WindowGroup {
            Group {
                if hasCompletedOnboarding {
                    RootTabView()
                        .task {
                            StoreService.shared.start()
                            // 画面遷移が完了しアプリがアクティブな状態で ATT ダイアログを安全に表示
                            try? await Task.sleep(for: .milliseconds(600))
                            await AdMobService.shared.requestTrackingAuthorizationIfNeeded()
                        }
                } else {
                    OnboardingView {
                        hasCompletedOnboarding = true
                    }
                }
            }
        }
        .modelContainer(for: TownScoreRecord.self)
    }
}
