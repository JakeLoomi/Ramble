import Foundation

/// What a key press means, kept apart from the Mac so it can be tested.
public struct Session: Sendable {
    public enum Mode: Sendable { case idle, listening, busy }
    public enum Act: Sendable { case none, start, finish, cancel }

    public private(set) var mode = Mode.idle
    public init() {}

    /// Press once to start, again to finish. Ignored while the last one is still being written.
    public mutating func pressed() -> Act {
        switch mode {
        case .idle: mode = .listening; return .start
        case .listening: mode = .busy; return .finish
        case .busy: return .none
        }
    }

    public mutating func cancelled() -> Act {
        guard mode == .listening else { return .none }
        mode = .idle
        return .cancel
    }

    /// Takes over from idle for work that doesn't start with listening.
    public mutating func beginRetry() -> Bool {
        guard mode == .idle else { return false }
        mode = .busy
        return true
    }

    public mutating func done() { mode = .idle }
}

/// How the text gets into the app in front. It has always been copied first.
public enum PasteRoute: Equatable, Sendable {
    case copyOnly
    case ourselves   // Ramble's own window, which needs no permission
    case straightToApp // the only way that works on macOS 27.3 with Choose Apps
    case everywhere  // the usual way, before 27.3

    public static func choose(appInFront: Bool, isRamble: Bool, allowed: Bool, perAppCheck: Bool, passwordField: Bool, modifiersHeld: Bool) -> PasteRoute {
        // A held modifier would turn Command-V into some other shortcut.
        if !appInFront || passwordField || modifiersHeld { return .copyOnly }
        if isRamble { return .ourselves }
        if !allowed { return .copyOnly }
        return perAppCheck ? .straightToApp : .everywhere
    }
}

/// Groq accepts about 13 minutes in one go, so stop after one part and write what was said.
public enum TimeLimit {
    public static let seconds = Shared.app.recording.partSeconds
    static let countdown = Shared.app.recording.countdown

    /// "0:30" for the last seconds, otherwise nil.
    public static func notice(after elapsed: Double) -> String? {
        let left = seconds - elapsed
        guard left < countdown else { return nil }
        return "0:" + String(format: "%02d", Int(max(0, left).rounded(.up)))
    }
}
