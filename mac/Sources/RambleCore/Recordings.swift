import Foundation

/// 16 kHz, 16-bit, mono sound.
public struct Sound: Sendable, Equatable {
    public var samples: Data

    public init(samples: Data) { self.samples = samples }

    /// Finds the sound inside a WAV file. Copes with extra sections, and with a file cut short by a crash.
    public init?(wav: Data) {
        let bytes = Data(wav) // starts counting at 0
        guard bytes.count > 12, bytes.prefix(4) == Data("RIFF".utf8), bytes[8..<12] == Data("WAVE".utf8) else { return nil }
        var at = 12
        while at + 8 <= bytes.count {
            let size = (0..<4).reduce(0) { $0 | Int(bytes[at + 4 + $1]) << (8 * $1) }
            let start = at + 8, end = start + size
            if bytes[at..<at + 4] == Data("data".utf8) {
                // The size is only filled in when a recording ends properly.
                let stop = size == 0 || end > bytes.count ? bytes.count : end
                samples = Data(bytes[start..<start + (stop - start) / 2 * 2])
                return
            }
            at = end + size % 2
        }
        return nil
    }

    public var wav: Data {
        var out = Data()
        func add(_ value: Int, _ bytes: Int) { for i in 0..<bytes { out.append(UInt8(truncatingIfNeeded: value >> (8 * i))) } }
        out += Data("RIFF".utf8); add(36 + samples.count, 4)
        out += Data("WAVEfmt ".utf8); add(16, 4)
        add(1, 2); add(1, 2); add(16000, 4); add(32000, 4); add(2, 2); add(16, 2)
        out += Data("data".utf8); add(samples.count, 4)
        return out + samples
    }

    /// Whisper invents words when given silence, and it would waste a free request.
    public var isSilent: Bool {
        let silence = Shared.app.recording.silence
        return samples.withUnsafeBytes { raw in
            !stride(from: 0, to: raw.count - 1, by: 2).contains { abs(Int(Int16(littleEndian: raw.loadUnaligned(fromByteOffset: $0, as: Int16.self)))) > silence }
        }
    }
}

/// Where recordings wait to be transcribed. One that is still here afterwards failed, or Ramble stopped part way,
/// so nothing said is ever lost without a second chance.
public struct Recordings: Sendable {
    public let folder: URL

    public init(folder: URL) { self.folder = folder }

    /// Readable by this user only, as recordings aren't encrypted.
    public func newFile() throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let stamp = String(format: "%013.0f", Date().timeIntervalSince1970 * 1000)
        return folder.appending(path: "recording-\(stamp)-\(UUID().uuidString.prefix(4)).wav")
    }

    /// Oldest first.
    public var waiting: [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.lastPathComponent.hasPrefix("recording-") && $0.pathExtension == "wav" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    public func delete(_ file: URL) { try? FileManager.default.removeItem(at: file) }

    /// Recording to clean text, or nil if nothing was said. The recording is only deleted once we have its words.
    public func text(from file: URL, using groq: Groq) async throws -> String? {
        let saved = try Data(contentsOf: file)
        guard let sound = Sound(wav: saved), !sound.isSilent else { delete(file); return nil }
        let heard = try await groq.transcribe(sound.wav)
        delete(file)
        var text: String?
        // Limit reached, no answer or a strange one: the rules still tidy it.
        if Editing.wordCount(heard.text) > 2 { text = try? await groq.edit(heard.text) }
        let clean = text ?? Cleaner.clean(heard.text, language: heard.language)
        return clean.isEmpty ? nil : clean
    }

    /// Everything that is waiting. Keeps the words it did get even if a later recording fails.
    public func retryAll(using groq: Groq) async -> (texts: [String], problem: Error?) {
        var texts: [String] = [], problem: Error?
        for file in waiting {
            do { if let text = try await text(from: file, using: groq) { texts.append(text) } }
            catch { problem = problem ?? error }
        }
        return (texts, problem)
    }
}
