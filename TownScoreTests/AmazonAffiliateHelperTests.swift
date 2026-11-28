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
}
