import Foundation
import MapKit
import CoreLocation

/// 地図上に表示する指定緊急避難場所・避難候補施設モデル
struct EvacuationSite: Identifiable, Sendable {
    let id = UUID()
    let name: String
    let coordinate: CLLocationCoordinate2D
    let distanceMeters: Double
}

/// 周辺の避難場所・公共施設（学校・公民館等）を検索するサービス
final class EvacuationSiteService: Sendable {
    func fetchNearbySites(around coordinate: CLLocationCoordinate2D, radiusMeters: CLLocationDistance = 1500) async -> [EvacuationSite] {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = "避難場所 小学校 公民館"
        request.region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: radiusMeters * 2,
            longitudinalMeters: radiusMeters * 2
        )

        let origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        let search = MKLocalSearch(request: request)

        do {
            let response = try await search.start()
            return response.mapItems.compactMap { item -> EvacuationSite? in
                guard let name = item.name else { return nil }
                let loc = CLLocation(
                    latitude: item.placemark.coordinate.latitude,
                    longitude: item.placemark.coordinate.longitude
                )
                let dist = loc.distance(from: origin)
                guard dist <= radiusMeters else { return nil }
                return EvacuationSite(
                    name: name,
                    coordinate: item.placemark.coordinate,
                    distanceMeters: dist
                )
            }
            .sorted { $0.distanceMeters < $1.distanceMeters }
            .prefix(12)
            .map { $0 }
        } catch {
            AppLogger.hazard.warning("避難場所検索に失敗しました: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }
}
