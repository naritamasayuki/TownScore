import XCTest
@testable import TownScore

final class AmazonAffiliateHelperTests: XCTestCase {
    func testJapanLocaleIncludesAssociateTag() {
        let url = AmazonAffiliateHelper.searchURL(
            keyword: "防災セット",
            locale: Locale(identifier: "ja_JP")
        )
        XCTAssertNotNil(url)
        XCTAssertEqual(url?.host, "www.amazon.co.jp")
        let query = URLComponents(url: url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertTrue(query.contains(URLQueryItem(name: "tag", value: "shirokumacamp-22")))
    }

    func testUSLocaleUsesAmazonComWithoutJapanTag() {
        let url = AmazonAffiliateHelper.searchURL(
            keyword: "emergency kit",
            locale: Locale(identifier: "en_US")
        )
        XCTAssertNotNil(url)
        XCTAssertEqual(url?.host, "www.amazon.com")
        let query = URLComponents(url: url!, resolvingAgainstBaseURL: false)?.queryItems ?? []
        XCTAssertFalse(query.contains(where: { $0.name == "tag" }))
    }

    func testEmptyKeywordReturnsNil() {
        XCTAssertNil(AmazonAffiliateHelper.searchURL(keyword: "   "))
    }

    func testAllAffiliateTopicsProduceValidURLs() {
        for topic in AffiliateRecommendationTopic.allCases {
            let jpURL = AmazonAffiliateHelper.searchURL(for: topic, locale: Locale(identifier: "ja_JP"))
            XCTAssertNotNil(jpURL, "Expected valid JP URL for topic \(topic.rawValue)")
            XCTAssertEqual(jpURL?.host, "www.amazon.co.jp")
            let jpQuery = URLComponents(url: jpURL!, resolvingAgainstBaseURL: false)?.queryItems ?? []
            XCTAssertTrue(jpQuery.contains(URLQueryItem(name: "tag", value: "shirokumacamp-22")))

            let usURL = AmazonAffiliateHelper.searchURL(for: topic, locale: Locale(identifier: "en_US"))
            XCTAssertNotNil(usURL, "Expected valid US URL for topic \(topic.rawValue)")
            XCTAssertEqual(usURL?.host, "www.amazon.com")
        }
    }

    func testAppStoreLinkHelperIncludesStoreURL() {
        XCTAssertEqual(AppStoreLinkHelper.storeURLString, "https://apps.apple.com/app/id6840305744")
        XCTAssertNotNil(AppStoreLinkHelper.storeURL)
        let singleMsg = AppStoreLinkHelper.scoreShareMessage(areaName: "渋谷駅周辺", totalScore: 84)
        XCTAssertTrue(singleMsg.contains(AppStoreLinkHelper.storeURLString))
        let cmpMsg = AppStoreLinkHelper.comparisonShareMessage(
            firstArea: "渋谷駅周辺",
            firstScore: 84,
            secondArea: "吉祥寺駅周辺",
            secondScore: 81
        )
        XCTAssertTrue(cmpMsg.contains(AppStoreLinkHelper.storeURLString))
    }
}
