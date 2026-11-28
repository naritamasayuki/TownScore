import XCTest
@testable import TownScore

final class HazardTileServiceTests: XCTestCase {
    func testTilePixelPositionTokyoStation() {
        let pos = HazardTileService.tilePixelPosition(
            latitude: 35.681236,
            longitude: 139.767125,
            zoom: 14
        )
        XCTAssertEqual(pos.z, 14)
        XCTAssertEqual(pos.x, 14552)
        XCTAssertEqual(pos.y, 6451)
        XCTAssertTrue((0...255).contains(pos.pixelX))
        XCTAssertTrue((0...255).contains(pos.pixelY))
    }

    func testDecodeElevationValidPositive() {
        // 10.00m -> x = 1000 -> R=0, G=3, B=232
        let elevation = HazardTileService.decodeElevation(r: 0, g: 3, b: 232)
        XCTAssertNotNil(elevation)
        XCTAssertEqual(elevation ?? 0, 10.0, accuracy: 0.001)
    }

    func testDecodeElevationInvalidSentinelReturnsNil() {
        XCTAssertNil(HazardTileService.decodeElevation(r: 128, g: 0, b: 0))
    }
}
