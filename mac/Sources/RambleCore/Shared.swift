import Foundation

/// Everything the Mac and Windows apps have in common, from the files in `shared` at the top of the repository.
public enum Shared {
    public struct App: Decodable, Sendable {
        public struct Style: Decodable, Sendable {
            public struct Longest: Decodable, Sendable { let times: Double, plus: Double }
            public let name: String, note: String
            let longest: Longest, shortest: Double
        }
        public struct Models: Decodable, Sendable {
            public struct Editor: Decodable, Sendable {
                let name: String, effort: String, styleEffort: String
                /// For a model that Groq lets write only so many a minute. It gets the shorter dictations, and is told how long an answer
                /// to expect: otherwise Groq assumes 2,048 and refuses.
                let mostTokens: Int?
            }
            let listen: [String], edit: [Editor]
        }
        public struct Recording: Decodable, Sendable { public let partSeconds: Double, countdown: Double, parts: Int, silence: Int }

        public struct Language: Decodable, Sendable { public let code: String, name: String, culture: String }
        public struct Limits: Decodable, Sendable { let requestsADay: Int, minutesADay: Int, minutesAnHour: Int, shortestSeconds: Double }

        public let styles: [Style], tones: [Style], languages: [String], appLanguages: [Language], models: Models, groqLimits: Limits, americanSpelling: [String]
        public let recording: Recording, colours: [String: String]
    }

    struct Prompts: Decodable, Sendable {
        let pieces: [String: [String]], prompts: [String: [String]]
        /// The two halves of every prompt but the plain one, each by the name of its style or tone.
        let layouts: [String: [String: [String]]], tones: [String: [String: [String]]]
    }

    struct Rules: Decodable, Sendable {
        let sorry: String, fillers: String, stutter: String, scrap: String, swap: String
        let kinds: [String], newValue: String, oldValue: String, named: String
    }

    public static let app: App = load("app")
    static let prompts: Prompts = load("prompts")
    static let rules: Rules = load("rules")

    /// build.sh puts them inside Ramble.app. Tests and `swift run` read them from the repository.
    static let folder: URL = {
        let bundled = Bundle.main.resourceURL?.appending(path: "shared")
        #if DEBUG
        if let bundled, FileManager.default.fileExists(atPath: bundled.path) { return bundled }
        return URL(filePath: #filePath).appending(path: "../../../../shared").standardizedFileURL
        #else
        return bundled!
        #endif
    }()

    static func load<T: Decodable>(_ name: String) -> T {
        do { return try JSONDecoder().decode(T.self, from: Data(contentsOf: folder.appending(path: name + ".json"))) }
        catch { fatalError("Ramble was built without a working shared/\(name).json: \(error)") }
    }
}
