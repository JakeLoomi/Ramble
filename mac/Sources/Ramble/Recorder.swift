import AVFoundation
import RambleCore

/// Records 16 kHz mono from the default microphone, straight to a file. The file can be swapped without losing a sample,
/// which is how a long dictation is cut into parts.
@MainActor final class Recorder {
    private var engine: AVAudioEngine?
    private var deck: Deck?
    private var watching: (any NSObjectProtocol)?
    /// Called if the recording can't carry on. What was said so far is in the file.
    var onStopped: () -> Void = {}

    var file: URL? { deck?.file }
    /// Of the file being written now.
    var seconds: Double { deck?.seconds ?? 0 }
    /// The loudest sample since last asked, 0 to 32767.
    func takePeak() -> Int { deck?.takePeak() ?? 0 }

    /// False if macOS wouldn't start it, usually because there is no microphone.
    func start(_ file: URL) -> Bool {
        guard AVCaptureDevice.default(for: .audio) != nil, let tape = try? Tape(file: file) else { return false }
        deck = Deck(tape)
        if listen() { return true }
        deck = nil
        tape.close()
        try? FileManager.default.removeItem(at: file)
        return false
    }

    /// Carries on into a new file and hands back the finished one. Nil if the new file couldn't be made.
    func split(into file: URL) -> URL? {
        guard let deck, let tape = try? Tape(file: file) else { return nil }
        return deck.swap(tape)
    }

    /// Stops and hands back the finished file.
    func stop() -> URL? {
        unlisten()
        defer { deck = nil }
        return deck?.close()
    }

    private func listen() -> Bool {
        guard let deck else { return false }
        let engine = AVAudioEngine()
        let input = engine.inputNode
        guard input.inputFormat(forBus: 0).sampleRate > 0 else { return false }
        deck.hear(from: input)
        engine.prepare()
        do { try engine.start() } catch {
            input.removeTap(onBus: 0)
            return false
        }
        self.engine = engine
        // Headphones plugged in or out, and so on: the engine stops by itself.
        watching = NotificationCenter.default.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.deviceChanged() }
        }
        return true
    }

    private func unlisten() {
        if let watching { NotificationCenter.default.removeObserver(watching) }
        watching = nil
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
    }

    /// A new engine picks up the new microphone, which can take a moment to be ready. The file carries on.
    private func deviceChanged() {
        unlisten()
        let mine = deck
        Task {
            for _ in 0..<10 {
                try? await Task.sleep(for: .milliseconds(200))
                guard deck === mine, engine == nil else { return }
                if listen() { return }
            }
            if deck === mine { onStopped() }
        }
    }
}

/// What the audio thread touches, behind a lock.
private final class Deck: @unchecked Sendable {
    private let lock = NSLock()
    private var tape: Tape
    private var peak = 0
    private var converter: AVAudioConverter?
    private let wanted = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: true)!

    init(_ tape: Tape) { self.tape = tape }

    var file: URL { lock.withLock { tape.file } }
    var seconds: Double { lock.withLock { tape.seconds } }

    func takePeak() -> Int {
        lock.withLock {
            defer { peak = 0 }
            return peak
        }
    }

    /// Set up here, away from the main actor, as the audio thread runs the closure.
    func hear(from input: AVAudioInputNode) {
        input.installTap(onBus: 0, bufferSize: 1600, format: nil) { [weak self] buffer, _ in self?.take(buffer) }
    }

    private func take(_ buffer: AVAudioPCMBuffer) {
        lock.withLock {
            if converter?.inputFormat != buffer.format {
                convert(nil)
                converter = AVAudioConverter(from: buffer.format, to: wanted)
                if buffer.format.channelCount > 1 { converter?.channelMap = [0] }
            }
            convert(buffer)
        }
    }

    /// Nil empties out what the converter is still holding.
    private func convert(_ buffer: AVAudioPCMBuffer?) {
        guard let converter else { return }
        let frames = Double(buffer?.frameLength ?? 4096) * wanted.sampleRate / converter.inputFormat.sampleRate
        guard let out = AVAudioPCMBuffer(pcmFormat: wanted, frameCapacity: AVAudioFrameCount(frames) + 1024) else { return }
        nonisolated(unsafe) var next = buffer
        let ending = buffer == nil
        converter.convert(to: out, error: nil) { _, status in
            if let one = next {
                next = nil
                status.pointee = .haveData
                return one
            }
            status.pointee = ending ? .endOfStream : .noDataNow
            return nil
        }
        guard out.frameLength > 0, let samples = out.int16ChannelData else { return }
        let data = Data(bytes: samples[0], count: Int(out.frameLength) * 2)
        peak = max(peak, Tape.peak(data))
        try? tape.add(data)
    }

    func swap(_ new: Tape) -> URL {
        lock.withLock {
            let old = tape
            tape = new
            old.close()
            return old.file
        }
    }

    func close() -> URL {
        lock.withLock {
            convert(nil)
            converter = nil
            tape.close()
            return tape.file
        }
    }
}
