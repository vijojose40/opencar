import XCTest
@testable import OpenCar

final class AddressResolverTests: XCTestCase {
    func testAddsHTTPSToDomain() {
        XCTAssertEqual(AddressResolver.resolve("example.com")?.absoluteString, "https://example.com")
    }

    func testSearchesPlainText() {
        XCTAssertEqual(AddressResolver.resolve("hello open car")?.absoluteString,
                       "https://www.google.com/search?q=hello%20open%20car")
    }

    func testKeepsHTTPSAddress() {
        XCTAssertEqual(AddressResolver.resolve("https://example.com/path")?.absoluteString,
                       "https://example.com/path")
    }

    func testRecognizesHLSAndMP4() {
        XCTAssertTrue(AddressResolver.isPlayableMedia(URL(string: "https://cdn.example/video.m3u8")!))
        XCTAssertTrue(AddressResolver.isPlayableMedia(URL(string: "https://cdn.example/video.mp4")!))
        XCTAssertFalse(AddressResolver.isPlayableMedia(URL(string: "https://example.com/watch")!))
    }
}
