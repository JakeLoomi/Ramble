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
    public func newFile(_ writing: Writing = .ramble) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        let stamp = String(format: "%013.0f", Date().timeIntervalSince1970 * 1000)
        // The mode is in the name, so a retry after a restart still knows it.
        return folder.appending(path: "recording-\(stamp)-\(UUID().uuidString.prefix(4)).\(writing.rawValue).wav")
    }

    /// Oldest first.
    public var waiting: [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.lastPathComponent.hasPrefix("recording-") && $0.pathExtension == "wav" }
            .sorted { $0.lastPathComponent < $1.lastPathComponent }
    }

    public func delete(_ file: URL) { try? FileManager.default.removeItem(at: file) }

    public func writing(of file: URL) -> Writing {
        Writing(rawValue: file.deletingPathExtension().pathExtension) ?? .ramble
    }

    /// What one recording turned into.
    public struct Written: Sendable, Equatable {
        public var text: String
        /// Why it couldn't be translated. The text is then what was said: keep it, never insert it.
        public var untranslated: String?
        /// Why it missed its style or tone, if it did.
        public var styleless: String?
    }

    /// Recording to clean text, or nil if nothing was said. The recording is only deleted once we have its words.
    public func write(_ file: URL, using groq: Groq, style: String = "As spoken", tone: String = "My tone", language: String = "English", words: [String] = [], usage: Usage? = nil) async throws -> Written? {
        let saved = try Data(contentsOf: file)
        guard let sound = Sound(wav: saved), !sound.isSilent else { delete(file); return nil }
        let heard = try await groq.transcribe(sound.wav, words: words)
        delete(file)
        usage?.add(heard)
        let how = writing(of: file)
        var text: String?, untranslated: String?, styleless: String?
        if how == .translate && !heard.text.isEmpty {
            do {
                text = try await groq.edit(heard.text, words: words, language: language)
                if text == nil { untranslated = T("the answer didn't look like a translation") }
            } catch { untranslated = Groq.friendly(error) }
        } else if how == .ramble && Editing.wordCount(heard.text) > 2 {
            var why = ""
            // Limit reached or no answer: the rules below still tidy it.
            do { text = try await groq.edit(heard.text, words: words, style: style, tone: tone, spoken: heard.language) }
            catch { why = Groq.friendly(error) + ". " }
            if text == nil && !Editing.plain(style: style, tone: tone) { styleless = why + T("Typed without your style or tone") }
        }
        let clean = text ?? Cleaner.clean(heard.text, language: heard.language, exact: how == .exact)
        if clean.isEmpty { return nil }
        usage?.addTotals(words: Editing.wordCount(clean), seconds: heard.seconds)
        return Written(text: clean, untranslated: untranslated, styleless: styleless)
    }
}
