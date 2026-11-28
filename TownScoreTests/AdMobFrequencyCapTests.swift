import XCTest
@testable import TownScore

final class AdMobFrequencyCapTests: XCTestCase {
    func testInterstitialRespectsScoreCountAndTimeInterval() {
        var policy = AdFrequencyPolicy(minIntervalSeconds: 180, showEveryNScores: 3)
        let t0 = Date(timeIntervalSince1970: 1_000_000)

        XCTAssertFalse(policy.shouldShowInterstitial(at: t0))
        XCTAssertFalse(policy.shouldShowInterstitial(at: t0.addingTimeInterval(10)))
        // 3回目で初回表示
        XCTAssertTrue(policy.shouldShowInterstitial(at: t0.addingTimeInterval(20)))

        // 3分未満では3回に達しても表示しない
        XCTAssertFalse(policy.shouldShowInterstitial(at: t0.addingTimeInterval(30)))
        XCTAssertFalse(policy.shouldShowInterstitial(at: t0.addingTimeInterval(40)))
        XCTAssertFalse(policy.shouldShowInterstitial(at: t0.addingTimeInterval(50)))

        // 3分経過後の次の採点では表示される
        XCTAssertTrue(policy.shouldShowInterstitial(at: t0.addingTimeInterval(210)))
    }
}
