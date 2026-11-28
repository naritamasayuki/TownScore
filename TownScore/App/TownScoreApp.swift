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
                        .onAppear {
                            AdMobService.shared.startIfNeeded()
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
