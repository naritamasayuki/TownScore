import Foundation
import MapKit
import CoreLocation

/// 周辺施設集計結果
struct PlaceSearchMetrics: Sendable, Equatable {
    let supermarketAndConvenienceCount: Int
    let drugstoreCount: Int
    let hospitalAndClinicCount: Int
    let policeCount: Int
    let stationCount: Int
    let busStopCount: Int
    let nearestStationDistanceMeters: Double?
    let parkCount: Int
    let cafeAndLibraryCount: Int
}

/// MapKit (MKLocalSearch) を使って周辺施設を並列集計するサービス
final class PlaceSearchService: Sendable {
    func fetchMetrics(around coordinate: CLLocationCoordinate2D) async -> PlaceSearchMetrics {
        async let markets = searchCount(
            categories: [.store, .foodMarket],
            queryFallback: "スーパー コンビニ",
            around: coordinate,
            radiusMeters: 700
        )
        async let drugstores = searchCount(
            categories: [.pharmacy],
            queryFallback: "ドラッグストア 薬局",
            around: coordinate,
            radiusMeters: 800
        )
        async let hospitals = searchCount(
            categories: [.hospital],
            queryFallback: "病院 クリニック",
            around: coordinate,
            radiusMeters: 1000
        )
        async let police = searchCount(
            categories: [.police],
            queryFallback: "交番 警察署",
            around: coordinate,
            radiusMeters: 1200
        )
        async let stations = searchStations(around: coordinate, radiusMeters: 1500)
        async let busStops = searchCount(
            categories: [],
            queryFallback: "バス停",
            around: coordinate,
            radiusMeters: 500
        )
        async let parks = searchCount(
            categories: [.park, .nationalPark],
            queryFallback: "公園",
            around: coordinate,
            radiusMeters: 800
        )
        async let cafesAndLibraries = searchCount(
            categories: [.cafe, .library],
            queryFallback: "カフェ 図書館",
            around: coordinate,
            radiusMeters: 800
        )

        let (
            marketCount,
            drugstoreCount,
            hospitalCount,
            policeCount,
            stationResult,
            busStopCount,
            parkCount,
            cafeLibraryCount
        ) = await (
            markets,
            drugstores,
            hospitals,
            police,
            stations,
            busStops,
            parks,
            cafesAndLibraries
        )

        return PlaceSearchMetrics(
            supermarketAndConvenienceCount: marketCount,
            drugstoreCount: drugstoreCount,
            hospitalAndClinicCount: hospitalCount,
            policeCount: policeCount,
            stationCount: stationResult.count,
            busStopCount: busStopCount,
            nearestStationDistanceMeters: stationResult.nearestDistanceMeters,
            parkCount: parkCount,
            cafeAndLibraryCount: cafeLibraryCount
        )
    }

    private func searchCount(
        categories: [MKPointOfInterestCategory],
        queryFallback: String,
        around coordinate: CLLocationCoordinate2D,
        radiusMeters: CLLocationDistance
    ) async -> Int {
        if !categories.isEmpty {
            let poiRequest = MKLocalPointsOfInterestRequest(center: coordinate, radius: radiusMeters)
            poiRequest.pointOfInterestFilter = MKPointOfInterestFilter(including: categories)
            let search = MKLocalSearch(request: poiRequest)
            do {
                let response = try await search.start()
                if !response.mapItems.isEmpty {
                    return response.mapItems.count
                }
            } catch {
                AppLogger.scoring.debug("POI検索フォールバック (\(queryFallback, privacy: .public)): \(error.localizedDescription, privacy: .public)")
            }
        }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = queryFallback
        request.region = MKCoordinateRegion(
            center: coordinate,
            latitudinalMeters: radiusMeters * 2,
            longitudinalMeters: radiusMeters * 2
        )

        let search = MKLocalSearch(request: request)
        do {
            let response = try await search.start()
            let origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
            let filtered = response.mapItems.filter { item in
                let loc = CLLocation(latitude: item.placemark.coordinate.latitude, longitude: item.placemark.coordinate.longitude)
                return loc.distance(from: origin) <= radiusMeters
            }
            return filtered.count
        } catch {
            AppLogger.scoring.warning("周辺施設検索失敗 (\(queryFallback, privacy: .public)): \(error.localizedDescription, privacy: .public)")
            return 0
        }
    }

    private func searchStations(
        around coordinate: CLLocationCoordinate2D,
        radiusMeters: CLLocationDistance
    ) async -> (count: Int, nearestDistanceMeters: Double?) {
        let poiRequest = MKLocalPointsOfInterestRequest(center: coordinate, radius: radiusMeters)
        poiRequest.pointOfInterestFilter = MKPointOfInterestFilter(including: [.publicTransport])
        let search = MKLocalSearch(request: poiRequest)
        let origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)

        do {
            let response = try await search.start()
            let items = response.mapItems
            let distances = items.map { item -> Double in
                let loc = CLLocation(latitude: item.placemark.coordinate.latitude, longitude: item.placemark.coordinate.longitude)
                return loc.distance(from: origin)
            }
            return (items.count, distances.min())
        } catch {
            AppLogger.scoring.warning("駅・公共交通検索に失敗しました: \(error.localizedDescription, privacy: .public)")
            return (0, nil)
        }
    }
}
