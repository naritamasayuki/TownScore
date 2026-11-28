import XCTest
@testable import TownScore

final class MunicipalSafetyServiceTests: XCTestCase {
    func testCalmResidentialDistrictReceivesPositiveAdjustment() {
        let context = MunicipalSafetyService.evaluateSafetyContext(areaName: "東京都 文京区周辺")
        XCTAssertEqual(context.municipalityName, "文京区")
        XCTAssertEqual(context.scoreAdjustment, 2)
        XCTAssertEqual(context.noteKey, "safety.note.calm_residential")
    }

    func testBusyDowntownDistrictReceivesCautiousAdjustment() {
        let context = MunicipalSafetyService.evaluateSafetyContext(areaName: "東京都 新宿区周辺")
        XCTAssertEqual(context.municipalityName, "新宿区")
        XCTAssertEqual(context.scoreAdjustment, -1)
        XCTAssertEqual(context.noteKey, "safety.note.busy_downtown")
    }

    func testUnknownDistrictFallsBackToStandard() {
        let context = MunicipalSafetyService.evaluateSafetyContext(areaName: "架空市テスト町周辺")
        XCTAssertEqual(context.scoreAdjustment, 0)
        XCTAssertEqual(context.noteKey, "safety.note.standard")
    }
}
