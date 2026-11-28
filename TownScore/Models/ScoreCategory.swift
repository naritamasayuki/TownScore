import Foundation
import SwiftUI

/// 街の評価軸（各20点満点×5項目＝合計100点）
enum ScoreCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case disaster
    case shopping
    case medical
    case transit
    case livability

    var id: String { rawValue }

    /// 1項目あたりの満点
    static let maxScorePerCategory: Int = 20

    /// UI表示用のローカライズ済み名称
    var localizedTitle: String {
        switch self {
        case .disaster:
            return String(localized: "category.disaster.title")
        case .shopping:
            return String(localized: "category.shopping.title")
        case .medical:
            return String(localized: "category.medical.title")
        case .transit:
            return String(localized: "category.transit.title")
        case .livability:
            return String(localized: "category.livability.title")
        }
    }

    /// レーダーチャート用の短縮ラベル
    var localizedShortTitle: String {
        switch self {
        case .disaster:
            return String(localized: "category.disaster.short")
        case .shopping:
            return String(localized: "category.shopping.short")
        case .medical:
            return String(localized: "category.medical.short")
        case .transit:
            return String(localized: "category.transit.short")
        case .livability:
            return String(localized: "category.livability.short")
        }
    }

    /// SF Symbols アイコン名
    var symbolName: String {
        switch self {
        case .disaster: return "shield.checkered"
        case .shopping: return "cart.fill"
        case .medical: return "cross.case.fill"
        case .transit: return "tram.fill"
        case .livability: return "leaf.fill"
        }
    }

    /// アクセントカラー
    var tintColor: Color {
        switch self {
        case .disaster: return .blue
        case .shopping: return .orange
        case .medical: return .red
        case .transit: return .indigo
        case .livability: return .green
        }
    }
}
