import XCTest
@testable import Poki

final class ObsidianIdeasTests: XCTestCase {
    private let date = Date(timeIntervalSince1970: 1_797_000_000) // 2026-12-11 in UTC
    private let utc = TimeZone(identifier: "UTC")!

    func testEntryIsOneLineWithDateAndNestedTags() {
        let line = ObsidianIdeas.entry(idea: "  用 CXL 做\n分层内存  ", tags: ["#内存", "CXL tiering", "内存", "a", "b"], date: date, timeZone: utc)
        XCTAssertEqual(line, "- 2026-12-11 14:40 用 CXL 做 分层内存 #idea/内存 #idea/CXL-tiering #idea/a")
    }

    func testEntryWithoutTagsUsesIdeaTag() {
        XCTAssertTrue(ObsidianIdeas.entry(idea: "x", tags: ["  ", "#"], date: date, timeZone: utc).hasSuffix(" x #idea"))
    }

    func testURLEncodesEveryReservedCharacter() throws {
        let url = try XCTUnwrap(ObsidianIdeas.url(for: "- a&b=c +d #idea"))
        XCTAssertEqual(url.scheme, "obsidian")
        XCTAssertTrue(url.absoluteString.contains("content=-%20a%26b%3Dc%20%2Bd%20%23idea&append=true&silent=true"))
        XCTAssertTrue(url.absoluteString.contains("vault=ob-career&file=002-notes%2F007%20ideas%2F"))
    }
}
