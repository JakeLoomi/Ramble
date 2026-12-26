import Foundation

/// Whether there is a newer Ramble. GitHub is asked once a day, nothing is downloaded, and nothing in the answer is used but
/// the version's number. Ported from Updates in the Windows app.
public struct Updates: Sendable, Equatable {
    public static let page = URL(string: "https://github.com/JakeLoomi/Ramble/releases/latest")!
    private static let day = 86_400.0, retry = 3_600.0, most = 256 * 1024

    /// When to ask next.
    public var next: Date
    /// The newest version seen, as in "v1.8.0".
    public var latest: String?

    public init() { next = .distantPast }

    /// From what was saved. Anything damaged is forgotten.
    public init(next: Any?, latest: Any?) {
        self.next = next as? Date ?? .distantPast
        self.latest = (latest as? String).flatMap { Self.number($0) == nil ? nil : $0 }
    }

    /// Nil for anything but "v" and three numbers.
    static func number(_ tag: String) -> [Int]? {
        guard tag.first == "v" else { return nil }
        let parts = tag.dropFirst().split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 3, parts.allSatisfy({ part in !part.isEmpty && part.count <= 6 && part.allSatisfy { $0.isASCII && $0.isNumber } }) else { return nil }
        return parts.compactMap { Int($0) }
    }

    /// The version to offer, as in "1.8.0", or nil.
    public func ready(on: Bool, current: String?) -> String? {
        guard on, let latest, let newest = Self.number(latest), let current, let mine = Self.number("v" + current),
              mine.lexicographicallyPrecedes(newest) else { return nil }
        return String(latest.dropFirst())
    }

    /// A time more than a day off means the clock has been put back.
    public func due(on: Bool, now: Date = Date()) -> Bool { on && (now >= next || next.timeIntervalSince(now) > Self.day) }

    /// A failure, or an answer that makes no sense, keeps what was known and waits an hour.
    public func after(_ answer: Data?, now: Date = Date()) -> Updates {
        struct Release: Decodable { let tag_name: String }
        let tag = answer.flatMap { try? JSONDecoder().decode(Release.self, from: $0) }?.tag_name
        let good = tag.flatMap { Self.number($0) == nil ? nil : $0 }
        var out = self
        out.next = now.addingTimeInterval(good == nil ? Self.retry : Self.day)
        out.latest = good ?? latest
        return out
    }

    /// No cookies or cache, so nothing ties one day's question to the next.
    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 10
        configuration.timeoutIntervalForResource = 10
        return URLSession(configuration: configuration)
    }()

    /// Nil when it didn't work.
    public static func ask() async -> Data? {
        var request = URLRequest(url: URL(string: "https://api.github.com/repos/JakeLoomi/Ramble/releases/latest")!)
        request.setValue("Ramble", forHTTPHeaderField: "User-Agent")
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("en", forHTTPHeaderField: "Accept-Language") // or the Mac adds your own languages
        do {
            let (bytes, response) = try await session.bytes(for: request)
            defer { bytes.task.cancel() }
            guard (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
            var data = Data()
            for try await byte in bytes {
                data.append(byte)
                if data.count > most { return nil }
            }
            return data
        } catch {
            return nil // never worth a message
        }
    }
}
