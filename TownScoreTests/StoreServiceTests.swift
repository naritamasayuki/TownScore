import XCTest
@testable import TownScore

@MainActor
final class StoreServiceTests: XCTestCase {
    override func tearDown() {
        StoreService.shared.setProUnlocked(false)
        super.tearDown()
    }

    func testProProductIDMatchesBundlePrefix() {
        XCTAssertEqual(
            StoreService.proLifetimeProductID,
            "com.naritamasayuki.townscore.pro.lifetime"
        )
    }

    func testProUnlockedBypassesDailyScoringQuota() {
        StoreService.shared.setProUnlocked(false)
        let service = AdMobService.shared

        // 無料で3回消費して上限に到達させる
        let testDate = Date(timeIntervalSince1970: 1_900_000_000)
        for _ in 0..<5 {
            service.incrementDailyScoreCount(now: testDate)
        }
        XCTAssertFalse(service.hasFreeScoringQuota(now: testDate))

        // Pro 解放時は常に true になる
        StoreService.shared.setProUnlocked(true)
        XCTAssertTrue(service.hasFreeScoringQuota(now: testDate))
    }
}
