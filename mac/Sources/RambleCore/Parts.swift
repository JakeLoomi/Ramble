import Foundation

/// Groq takes about 13 minutes in one upload. So a long dictation is sent in parts: near the end of each one the bar
/// counts down, and Ramble cuts at the next pause and carries on listening.
public struct Parts: Sendable {
    public enum Next: Equatable, Sendable { case carryOn, send, finish }

    static var seconds: Double { Shared.app.recording.partSeconds }
    static var countdown: Double { Shared.app.recording.countdown }
    static var most: Int { Shared.app.recording.parts }
    /// Peak below this, out of 32767, counts as quiet.
    static let hush = 500
    /// Ticks of 50 ms.
    static let pause = 10

    public private(set) var sent = 0
    private var quiet = 0

    public init() {}

    /// Every 50 ms, with how long this part has run and the loudest sample since last time.
    public mutating func tick(elapsed: Double, peak: Int) -> Next {
        // ponytail: a fixed idea of quiet. In a noisy room it cuts when the countdown ends instead.
        quiet = peak < Self.hush ? quiet + 1 : 0
        let left = Self.seconds - elapsed
        guard left <= 0 || (left < Self.countdown && quiet >= Self.pause) else { return .carryOn }
        if sent == Self.most - 1 { return .finish }
        sent += 1
        return .send
    }

    /// "0:30" for the last seconds of a part, "Saved" just after one, otherwise nil.
    public func notice(elapsed: Double) -> String? {
        let left = Self.seconds - elapsed
        if left < Self.countdown { return "0:" + String(format: "%02d", Int(max(0, left).rounded(.up))) }
        return sent > 0 && elapsed < 2 ? T("Saved") : nil
    }
}
