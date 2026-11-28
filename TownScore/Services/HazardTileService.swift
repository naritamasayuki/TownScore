import Foundation
import CoreLocation
import UIKit

/// タイル座標とタイル内ピクセル位置
struct TilePixelPosition: Equatable, Sendable {
    let x: Int
    let y: Int
    let z: Int
    let pixelX: Int
    let pixelY: Int
}

/// 国土交通省ハザードマップタイルおよび国土地理院標高タイルを解析するサービス
final class HazardTileService: Sendable {
    private let session: URLSession

    init(session: URLSession? = nil) {
        if let session {
            self.session = session
        } else {
            let config = URLSessionConfiguration.default
            config.timeoutIntervalForRequest = 8
            config.timeoutIntervalForResource = 12
            self.session = URLSession(configuration: config)
        }
    }

    /// 緯度経度・ズームレベルから Web Mercator タイル座標および256x256内ピクセル座標を算出
    static func tilePixelPosition(
        latitude: Double,
        longitude: Double,
        zoom: Int
    ) -> TilePixelPosition {
        let clampedLat = max(-85.05112878, min(85.05112878, latitude))
        let n = pow(2.0, Double(zoom))
        let xFloat = (longitude + 180.0) / 360.0 * n
        let latRad = clampedLat * .pi / 180.0
        let yFloat = (1.0 - log(tan(latRad) + 1.0 / cos(latRad)) / .pi) / 2.0 * n

        let maxIndex = Int(n) - 1
        let tileX = max(0, min(maxIndex, Int(floor(xFloat))))
        let tileY = max(0, min(maxIndex, Int(floor(yFloat))))

        let pixelX = max(0, min(255, Int((xFloat - Double(tileX)) * 256.0)))
        let pixelY = max(0, min(255, Int((yFloat - Double(tileY)) * 256.0)))

        return TilePixelPosition(x: tileX, y: tileY, z: zoom, pixelX: pixelX, pixelY: pixelY)
    }

    /// 国土地理院 標高タイル（dem_png）の RGB ピクセル値から標高（m）をデコード
    /// 無効値 (R=128, G=0, B=0) の場合は nil を返す
    static func decodeElevation(r: UInt8, g: UInt8, b: UInt8) -> Double? {
        if r == 128 && g == 0 && b == 0 {
            return nil
        }
        let x = (Int(r) << 16) + (Int(g) << 8) + Int(b)
        let threshold = 1 << 23
        let value = x < threshold ? Double(x) : Double(x - (1 << 24))
        return value * 0.01
    }

    /// 指定座標のハザード・標高情報を並列取得して解析
    func analyzeHazard(at coordinate: CLLocationCoordinate2D) async -> HazardAnalysisSummary {
        async let elevation = fetchElevation(at: coordinate)
        async let flood = checkHazardPixel(type: .flood, at: coordinate)
        async let landslide = checkHazardPixel(type: .landslide, at: coordinate)
        async let tsunami = checkHazardPixel(type: .tsunami, at: coordinate)

        let (elevResult, floodResult, landslideResult, tsunamiResult) = await (
            elevation,
            flood,
            landslide,
            tsunami
        )

        let anySucceeded = elevResult.succeeded || floodResult.succeeded || landslideResult.succeeded || tsunamiResult.succeeded

        return HazardAnalysisSummary(
            elevationMeters: elevResult.value,
            hasFloodRisk: floodResult.hasRisk,
            hasLandslideRisk: landslideResult.hasRisk,
            hasTsunamiRisk: tsunamiResult.hasRisk,
            dataFetchSucceeded: anySucceeded
        )
    }

    private func fetchElevation(at coordinate: CLLocationCoordinate2D) async -> (value: Double?, succeeded: Bool) {
        let zoom = 14
        let pos = Self.tilePixelPosition(latitude: coordinate.latitude, longitude: coordinate.longitude, zoom: zoom)
        let urlString = "https://cyberjapandata.gsi.go.jp/xyz/dem_png/\(pos.z)/\(pos.x)/\(pos.y).png"
        guard let url = URL(string: urlString) else { return (nil, false) }

        do {
            let (data, response) = try await session.data(from: url)
            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode),
                  let image = UIImage(data: data),
                  let rgba = Self.pixelRGBA(in: image, x: pos.pixelX, y: pos.pixelY) else {
                return (nil, false)
            }
            let elevation = Self.decodeElevation(r: rgba.r, g: rgba.g, b: rgba.b)
            return (elevation, true)
        } catch {
            AppLogger.hazard.error("標高タイル取得に失敗しました: \(error.localizedDescription, privacy: .public)")
            return (nil, false)
        }
    }

    private func checkHazardPixel(type: HazardType, at coordinate: CLLocationCoordinate2D) async -> (hasRisk: Bool, succeeded: Bool) {
        guard let template = type.tileURLTemplate else { return (false, true) }
        let zoom = 15
        let pos = Self.tilePixelPosition(latitude: coordinate.latitude, longitude: coordinate.longitude, zoom: zoom)
        let urlString = template
            .replacingOccurrences(of: "{z}", with: "\(pos.z)")
            .replacingOccurrences(of: "{x}", with: "\(pos.x)")
            .replacingOccurrences(of: "{y}", with: "\(pos.y)")
        guard let url = URL(string: urlString) else { return (false, false) }

        do {
            let (data, response) = try await session.data(from: url)
            guard let httpResponse = response as? HTTPURLResponse else { return (false, false) }
            // 国交省タイルは該当区域が全く無いタイルに対して 404 を返す仕様
            if httpResponse.statusCode == 404 {
                return (false, true)
            }
            guard (200...299).contains(httpResponse.statusCode),
                  let image = UIImage(data: data) else {
                return (false, false)
            }

            // 対象座標および周囲3x3ピクセルに不透明色があるかで判定
            for dy in -1...1 {
                for dx in -1...1 {
                    let px = max(0, min(255, pos.pixelX + dx))
                    let py = max(0, min(255, pos.pixelY + dy))
                    if let rgba = Self.pixelRGBA(in: image, x: px, y: py), rgba.a > 20 {
                        return (true, true)
                    }
                }
            }
            return (false, true)
        } catch {
            AppLogger.hazard.error("ハザードタイル取得に失敗しました (\(type.rawValue, privacy: .public)): \(error.localizedDescription, privacy: .public)")
            return (false, false)
        }
    }

    private static func pixelRGBA(in image: UIImage, x: Int, y: Int) -> (r: UInt8, g: UInt8, b: UInt8, a: UInt8)? {
        guard let cgImage = image.cgImage else { return nil }
        let width = cgImage.width
        let height = cgImage.height
        guard x >= 0, x < width, y >= 0, y < height else { return nil }

        var pixelData = [UInt8](repeating: 0, count: 4)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: &pixelData,
            width: 1,
            height: 1,
            bitsPerComponent: 8,
            bytesPerRow: 4,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else {
            return nil
        }

        context.draw(
            cgImage,
            in: CGRect(x: -x, y: -(height - 1 - y), width: width, height: height)
        )

        return (pixelData[0], pixelData[1], pixelData[2], pixelData[3])
    }
}
