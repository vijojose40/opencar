import Foundation

enum AddressResolver {
    static func resolve(_ input: String) -> URL? {
        let value = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { return nil }

        if let url = URL(string: value),
           let scheme = url.scheme?.lowercased(),
           ["http", "https"].contains(scheme),
           url.host != nil {
            return url
        }

        if !value.contains(where: \.isWhitespace), value.contains("."),
           let url = URL(string: "https://\(value)"), url.host != nil {
            return url
        }

        let query = value.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? value
        return URL(string: "https://www.google.com/search?q=\(query)")
    }

    static func isPlayableMedia(_ url: URL) -> Bool {
        ["mp4", "m4v", "mov", "m3u8"].contains(url.pathExtension.lowercased())
    }
}
