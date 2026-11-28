import Foundation

/// 地図に重ね合わせ表示するハザードマップの種別
enum HazardType: String, CaseIterable, Identifiable, Sendable {
    case none
    case flood
    case landslide
    case tsunami

    var id: String { rawValue }

    /// 表示名（多言語対応）
    var localizedTitle: String {
        switch self {
        case .none:
            return String(localized: "hazard.none")
        case .flood:
            return String(localized: "hazard.flood")
        case .landslide:
            return String(localized: "hazard.landslide")
        case .tsunami:
            return String(localized: "hazard.tsunami")
        }
    }

    /// 国土交通省「重ねるハザードマップ」タイルURLテンプレート
    /// 出典: 国土交通省ハザードマップポータルサイト
    var tileURLTemplate: String? {
        switch self {
        case .none:
            return nil
        case .flood:
            return "https://disaportaldata.gsi.go.jp/raster/01_flood_l2_shinsuishin_data/{z}/{x}/{y}.png"
        case .landslide:
            return "https://disaportaldata.gsi.go.jp/raster/05_dosekiryukeikaikuiki/{z}/{x}/{y}.png"
        case .tsunami:
            return "https://disaportaldata.gsi.go.jp/raster/04_tsunami_newlegend_data/{z}/{x}/{y}.png"
        }
    }

    /// タイル有効ズームレベル上限（国交省タイル仕様に準拠）
    var maximumZoomLevel: Int { 17 }

    /// タイル有効ズームレベル下限
    var minimumZoomLevel: Int { 2 }
}
