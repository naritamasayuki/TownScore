import SwiftUI

/// メインのタブナビゲーションビュー
struct RootTabView: View {
    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("tab.home", systemImage: "map.fill")
                }

            ExploreTownsView()
                .tabItem {
                    Label("tab.explore", systemImage: "dice.fill")
                }

            TownComparisonView()
                .tabItem {
                    Label("tab.comparison", systemImage: "arrow.left.arrow.right")
                }

            HistoryView()
                .tabItem {
                    Label("tab.history", systemImage: "clock.arrow.circlepath")
                }
        }
    }
}
