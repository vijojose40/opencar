import Foundation

func expect(_ condition: @autoclosure () -> Bool, _ message: String) {
    guard condition() else {
        fputs("FAIL: \(message)\n", stderr)
        exit(1)
    }
}

expect(AddressResolver.resolve("example.com")?.absoluteString == "https://example.com", "domain gets HTTPS")
expect(AddressResolver.resolve("hello open car")?.absoluteString == "https://www.google.com/search?q=hello%20open%20car", "plain text becomes a search")
expect(AddressResolver.resolve("https://example.com/path")?.absoluteString == "https://example.com/path", "HTTPS URL is preserved")
expect(AddressResolver.isPlayableMedia(URL(string: "https://cdn.example/video.m3u8")!), "HLS is recognized")
expect(AddressResolver.isPlayableMedia(URL(string: "https://cdn.example/video.mp4")!), "MP4 is recognized")
expect(!AddressResolver.isPlayableMedia(URL(string: "https://example.com/watch")!), "ordinary web page is not media")

print("Passed 6 address and media resolver checks")
