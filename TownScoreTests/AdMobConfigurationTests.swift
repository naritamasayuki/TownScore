import XCTest
@testable import TownScore

final class AdMobConfigurationTests: XCTestCase {
    func testDebugBuildAlwaysUsesTestFallback() {
        let resolved = AdMobConfiguration.resolveUnitID(
            production: "ca-app-pub-1234567890123456/0987654321",
            testFallback: AdMobConfiguration.testBannerUnitID,
            isDebugBuild: true
        )
        XCTAssertEqual(resolved, AdMobConfiguration.testBannerUnitID)
    }

    func testReleaseBuildUsesProductionIDWhenConfigured() {
        let prodID = "ca-app-pub-1234567890123456/0987654321"
        let resolved = AdMobConfiguration.resolveUnitID(
            production: prodID,
            testFallback: AdMobConfiguration.testBannerUnitID,
            isDebugBuild: false
        )
        XCTAssertEqual(resolved, prodID)
    }

    func testReleaseBuildFallsBackToTestIDWhenProductionEmpty() {
        let resolved = AdMobConfiguration.resolveUnitID(
            production: "   ",
            testFallback: AdMobConfiguration.testBannerUnitID,
            isDebugBuild: false
        )
        XCTAssertEqual(resolved, AdMobConfiguration.testBannerUnitID)
        XCTAssertTrue(AdMobConfiguration.isUsingTestIDs(isDebugBuild: false, productionBanner: ""))
    }
}
