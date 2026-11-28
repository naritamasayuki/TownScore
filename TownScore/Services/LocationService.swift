import Foundation
import CoreLocation
import MapKit
import Observation

/// 位置情報の取得および住所・駅名検索を担当するサービス
@MainActor
@Observable
final class LocationService: NSObject, CLLocationManagerDelegate {
    private let manager = CLLocationManager()
    private var locationContinuation: CheckedContinuation<CLLocationCoordinate2D, Error>?

    var authorizationStatus: CLAuthorizationStatus = .notDetermined
    var currentCoordinate: CLLocationCoordinate2D?

    enum LocationError: LocalizedError {
        case permissionDenied
        case locationUnavailable
        case searchNotFound

        var errorDescription: String? {
            switch self {
            case .permissionDenied:
                return String(localized: "error.location.permission_denied")
            case .locationUnavailable:
                return String(localized: "error.location.unavailable")
            case .searchNotFound:
                return String(localized: "error.location.search_not_found")
            }
        }
    }

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
        authorizationStatus = manager.authorizationStatus
    }

    func requestPermissionIfNeeded() {
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
    }

    /// 現在地を1回取得する
    func fetchCurrentLocation() async throws -> CLLocationCoordinate2D {
        let status = manager.authorizationStatus
        if status == .denied || status == .restricted {
            throw LocationError.permissionDenied
        }
        if status == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }

        return try await withCheckedThrowingContinuation { continuation in
            self.locationContinuation = continuation
            manager.requestLocation()
        }
    }

    /// 住所または駅名クエリから座標と表示名（抽象化済み）を検索する
    func searchLocation(query: String) async throws -> (coordinate: CLLocationCoordinate2D, displayName: String) {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw LocationError.searchNotFound
        }

        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = trimmed
        // 日本国内を優先しつつ汎用検索
        request.region = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 35.6812, longitude: 139.7671),
            span: MKCoordinateSpan(latitudeDelta: 10.0, longitudeDelta: 10.0)
        )

        let search = MKLocalSearch(request: request)
        let response = try await search.start()
        guard let item = response.mapItems.first else {
            throw LocationError.searchNotFound
        }

        let coord = item.placemark.coordinate
        let abstracted = await abstractAreaName(for: coord, fallbackHint: item.name)
        return (coord, abstracted)
    }

    /// プライバシー保護のため、詳細な番地・建物名を除いた「〇〇市〇〇区周辺」形式の名称を生成
    func abstractAreaName(for coordinate: CLLocationCoordinate2D, fallbackHint: String? = nil) async -> String {
        let geocoder = CLGeocoder()
        let location = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        do {
            let placemarks = try await geocoder.reverseGeocodeLocation(location)
            if let placemark = placemarks.first {
                let parts = [placemark.locality, placemark.subLocality]
                    .compactMap { $0 }
                    .filter { !$0.isEmpty }
                if !parts.isEmpty {
                    let joined = parts.joined(separator: " ")
                    return String(format: String(localized: "area.around_format"), joined)
                }
                if let admin = placemark.administrativeArea, !admin.isEmpty {
                    return String(format: String(localized: "area.around_format"), admin)
                }
            }
        } catch {
            AppLogger.location.warning("逆ジオコーディングに失敗しました: \(error.localizedDescription, privacy: .public)")
        }

        if let fallbackHint, !fallbackHint.isEmpty {
            return String(format: String(localized: "area.around_format"), fallbackHint)
        }
        return String(localized: "area.unknown")
    }

    // MARK: - CLLocationManagerDelegate

    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        let status = manager.authorizationStatus
        Task { @MainActor in
            self.authorizationStatus = status
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let coordinate = locations.first?.coordinate else { return }
        Task { @MainActor in
            self.currentCoordinate = coordinate
            self.locationContinuation?.resume(returning: coordinate)
            self.locationContinuation = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            AppLogger.location.error("現在地取得に失敗しました: \(error.localizedDescription, privacy: .public)")
            self.locationContinuation?.resume(throwing: LocationError.locationUnavailable)
            self.locationContinuation = nil
        }
    }
}
