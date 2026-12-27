import Foundation
import CoreLocation

/// 人気エリアの地域区分
enum TownRegionFilter: String, CaseIterable, Identifiable {
    case all
    case kanto
    case kansai
    case regional

    var id: String { rawValue }

    var localizedTitle: String {
        switch self {
        case .all: return String(localized: "explore.region.all")
        case .kanto: return String(localized: "explore.region.kanto")
        case .kansai: return String(localized: "explore.region.kansai")
        case .regional: return String(localized: "explore.region.regional")
        }
    }
}

/// 全国・人気駅ランキング / 街ガチャ用のプリセット街データ
struct PresetTown: Identifiable, Hashable, Sendable {
    let id: String
    let areaName: String
    let subtitle: String
    let region: TownRegionFilter
    let latitude: Double
    let longitude: Double
    let popularityRank: Int

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
}

enum TownPresetCatalog {
    static let allTowns: [PresetTown] = [
        PresetTown(id: "kichijoji", areaName: "吉祥寺駅周辺", subtitle: "自然・買い物・都心アクセスが高水準", region: .kanto, latitude: 35.7031, longitude: 139.5798, popularityRank: 1),
        PresetTown(id: "yokohama", areaName: "横浜駅周辺", subtitle: "商業・交通が充実した神奈川の中核", region: .kanto, latitude: 35.4658, longitude: 139.6223, popularityRank: 2),
        PresetTown(id: "omiya", areaName: "大宮駅周辺", subtitle: "新幹線・複数路線で北関東の拠点", region: .kanto, latitude: 35.9063, longitude: 139.6240, popularityRank: 3),
        PresetTown(id: "ebisu", areaName: "恵比寿駅周辺", subtitle: "治安と飲食店・利便性のバランスが人気", region: .kanto, latitude: 35.6467, longitude: 139.7101, popularityRank: 4),
        PresetTown(id: "musashikosugi", areaName: "武蔵小杉駅周辺", subtitle: "都心・横浜の両方面へ好アクセス", region: .kanto, latitude: 35.5758, longitude: 139.6594, popularityRank: 5),
        PresetTown(id: "umeda", areaName: "大阪梅田駅周辺", subtitle: "関西最大の商業・交通ハブエリア", region: .kansai, latitude: 34.7025, longitude: 135.4959, popularityRank: 6),
        PresetTown(id: "futakotamagawa", areaName: "二子玉川駅周辺", subtitle: "ファミリー層に人気の商業＆自然環境", region: .kanto, latitude: 35.6115, longitude: 139.6272, popularityRank: 7),
        PresetTown(id: "nakameguro", areaName: "中目黒駅周辺", subtitle: "落ち着きと利便を兼ね備えた人気住宅街", region: .kanto, latitude: 35.6443, longitude: 139.6991, popularityRank: 8),
        PresetTown(id: "shibuya", areaName: "渋谷駅周辺", subtitle: "交通・買い物・医療が徒歩圏に密集", region: .kanto, latitude: 35.6580, longitude: 139.7016, popularityRank: 9),
        PresetTown(id: "kitasenju", areaName: "北千住駅周辺", subtitle: "5路線乗り入れ＆コスパの良い生活圏", region: .kanto, latitude: 35.7495, longitude: 139.8050, popularityRank: 10),
        PresetTown(id: "nishinomiya", areaName: "西宮北口駅周辺", subtitle: "関西で住みたい街上位の文教・商業エリア", region: .kansai, latitude: 34.7458, longitude: 135.3574, popularityRank: 11),
        PresetTown(id: "tennoji", areaName: "天王寺駅周辺", subtitle: "商業施設・公園・医療が揃う南の拠点", region: .kansai, latitude: 34.6462, longitude: 135.5132, popularityRank: 12),
        PresetTown(id: "karasuma", areaName: "烏丸・四条周辺", subtitle: "京都中心部の生活利便＆歴史エリア", region: .kansai, latitude: 35.0037, longitude: 135.7596, popularityRank: 13),
        PresetTown(id: "sannomiya", areaName: "神戸三宮駅周辺", subtitle: "海と山に近く利便性も高い人気都市", region: .kansai, latitude: 34.6937, longitude: 135.1955, popularityRank: 14),
        PresetTown(id: "sapporo", areaName: "札幌・大通周辺", subtitle: "生活インフラと緑が整う北海道の中核", region: .regional, latitude: 43.0600, longitude: 141.3536, popularityRank: 15),
        PresetTown(id: "sendai", areaName: "仙台駅周辺", subtitle: "杜の都の利便性と落ち着いた街並み", region: .regional, latitude: 38.2601, longitude: 140.8824, popularityRank: 16),
        PresetTown(id: "nagoya", areaName: "名古屋・栄周辺", subtitle: "東海圏の商業・交通・医療の中心地", region: .regional, latitude: 35.1698, longitude: 136.9082, popularityRank: 17),
        PresetTown(id: "hakata", areaName: "博多駅周辺", subtitle: "空港至近で利便性抜群の九州拠点", region: .regional, latitude: 33.5897, longitude: 130.4207, popularityRank: 18),
        PresetTown(id: "funabashi", areaName: "船橋駅周辺", subtitle: "千葉方面で買い物・路線数が充実", region: .kanto, latitude: 35.7017, longitude: 139.9853, popularityRank: 19),
        PresetTown(id: "naha", areaName: "那覇・おもろまち周辺", subtitle: "商業・医療・モノレールが揃う新都心", region: .regional, latitude: 26.2233, longitude: 127.6946, popularityRank: 20)
    ]

    static func towns(for region: TownRegionFilter) -> [PresetTown] {
        guard region != .all else { return allTowns }
        return allTowns.filter { $0.region == region }
    }

    static func randomTown(for region: TownRegionFilter = .all, excludingID: String? = nil) -> PresetTown {
        let candidates = towns(for: region).filter { $0.id != excludingID }
        return candidates.randomElement() ?? allTowns[0]
    }
}
