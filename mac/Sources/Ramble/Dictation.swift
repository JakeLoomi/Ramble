import AVFoundation
import AppKit
import RambleCore

/// Everything Ramble does, from the shortcut to the text. Settings and saved things are in Dictation+Settings.swift.
@MainActor @Observable final class Dictation {
    private(set) var session = Session()
    /// How this dictation, or the last one, is being written.
    private(set) var writing = Writing.ramble
    var lastText: String?
    /// Recordings waiting for another try.
    private(set) var failed = 0

    var key: String?
    var microphone = AVCaptureDevice.authorizationStatus(for: .audio)
    var checkingKey = false
    var keyNote: String?

    // ---- the choices, saved as they change
    var style = Choices.styles[0]
    var tone = Choices.tones[0]
    /// The line of shortcuts under the bar.
    var showHints = true
    /// The style and tone above the bar.
    var labels = Labels()
    var language = Choices.defaultLanguage()
    var recent: [String] = []
    var appLanguage = "en"
    var openAtLogin = false
    var loginNote: String?
    /// Whether to ask GitHub for a newer version, and what it last said.
    var checkUpdates = true
    var updates = Updates()
    @ObservationIgnored var checking = false

    // ---- shortcuts
    var dictate = Shortcut.dictate
    var exact = Shortcut.exact
    var translate = Shortcut.translate
    var open = Shortcut.open
    /// Which shortcut is waiting for new keys, if any.
    var changing: String?
    /// What to say under a shortcut, by its name: how to change it, or what is wrong with it.
    var shortcutNotes: [String: String] = [:]

    // ---- saved things, read by `reload`
    var history: [History.Entry] = []
    /// Set when the history is there but can't be opened.
    var historyProblem: String?
    var words: [String] = []
    var figures = Usage.Figures()

    @ObservationIgnored var openWindow: () -> Void = {}
    /// For when there is no key, or no microphone.
    @ObservationIgnored var openSetup: () -> Void = {}
    @ObservationIgnored var hotKeys: [UInt32?] = []
    @ObservationIgnored var monitor: Any?
    @ObservationIgnored private let recorder = Recorder()
    @ObservationIgnored let folder = URL.applicationSupportDirectory.appending(path: "Ramble")
    @ObservationIgnored var recordings: Recordings { Recordings(folder: folder.appending(path: "Recordings")) }
    @ObservationIgnored var pastDictations: History { History(file: folder.appending(path: "history.dat"), key: Keychain.historyKey) }
    @ObservationIgnored var dictionary: Words { Words(file: folder.appending(path: "words.txt")) }
    @ObservationIgnored var usage: Usage { Usage(folder: folder) }
    @ObservationIgnored private lazy var bar = Bar(
        cancel: { [unowned self] in cancel() },
        finish: { [unowned self] in if session.mode == .listening { toggle(writing) } },
        chosen: { [unowned self] in pick($0, $1) })
    @ObservationIgnored private var escape: UInt32?
    @ObservationIgnored private var tab: UInt32?
    @ObservationIgnored private var shiftTab: UInt32?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var parts = Parts()
    @ObservationIgnored private var sent: [Part] = []
    /// Recordings being transcribed now, so they don't count as failed.
    @ObservationIgnored private var inFlight: Set<String> = []

    private struct Part {
        let file: URL, style: String, tone: String, language: String
        let text: Task<Recordings.Written?, any Error>
    }

    var ready: Bool { key != nil && microphone == .authorized }

    init() {
        loadChoices() // first, as it sets the language of everything after
        do { key = try Keychain.load() } catch { keyNote = error.localizedDescription }
        recorder.onStopped = { [weak self] in
            guard let self, session.mode == .listening else { return }
            toggle(writing)
        }
        listenForShortcuts()
        reload()
    }

    // ---- dictating

    /// The shortcuts, the menu and the bar's tick all come here. Either shortcut finishes, in the mode it started.
    func toggle(_ how: Writing = .ramble) {
        refresh()
        guard ready || session.mode != .idle else { openSetup(); return }
        switch session.pressed() {
        case .start: start(how)
        case .finish: Task { await finish() }
        case .cancel, .none: break
        }
    }

    private func start(_ how: Writing) {
        writing = how
        do {
            guard recorder.start(try recordings.newFile(how)) else { throw GroqError(message: T("No microphone found")) }
        } catch {
            _ = session.cancelled()
            bar.flash(error.localizedDescription)
            return
        }
        parts = Parts()
        labels.started()
        sent = []
        if how == .translate { useRecent(language) }
        // Only while listening, so Esc and Tab are normal the rest of the time.
        escape = HotKeys.add(.escape) { [unowned self] in cancel() }
        if how != .exact { tab = HotKeys.add(.tab) { [unowned self] in nextChoice() } }
        if how == .ramble { shiftTab = HotKeys.add(.shiftTab) { [unowned self] in nextTone() } }
        bar.listening()
        showChoice()
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tick() } }
        RunLoop.main.add(timer, forMode: .common) // keeps going while a menu is open
        self.timer = timer
    }

    private func tick() {
        guard session.mode == .listening else { return }
        let peak = recorder.takePeak()
        bar.push(Double(peak) / 32768)
        switch parts.tick(elapsed: recorder.seconds, peak: peak) {
        case .carryOn: break
        case .send:
            if let next = try? recordings.newFile(writing), let done = recorder.split(into: next) { sent.append(part(done)) }
        case .finish: toggle(writing)
        }
        let notice = parts.notice(elapsed: recorder.seconds)
        if bar.state.notice != notice { bar.state.notice = notice }
    }

    private func stopListening() {
        timer?.invalidate()
        timer = nil
        HotKeys.remove(escape)
        HotKeys.remove(tab)
        HotKeys.remove(shiftTab)
        escape = nil
        tab = nil
        shiftTab = nil
    }

    func cancel() {
        guard session.cancelled() == .cancel else { return }
        stopListening()
        if let file = recorder.stop() { recordings.delete(file) }
        bar.hide()
        // Parts already sent still reach History, so a slip of the finger never costs ten minutes.
        for part in sent {
            Task {
                _ = try? await part.text.value
                recordings.delete(part.file)
                inFlight.remove(part.file.lastPathComponent)
                countFailed()
            }
        }
        sent = []
        countFailed()
    }

    /// Sends one recording off, with the style, tone and language showing now.
    private func part(_ file: URL) -> Part {
        inFlight.insert(file.lastPathComponent)
        let style = style, tone = tone, language = language
        return Part(file: file, style: style, tone: tone, language: language, text: Task { try await write(file, style: style, tone: tone, language: language) })
    }

    /// One recording to text, noting it in History.
    private func write(_ file: URL, style: String, tone: String, language: String) async throws -> Recordings.Written? {
        guard let key else { throw GroqError(message: T("Groq rejected the API key")) }
        defer { reloadFigures() }
        guard var written = try await recordings.write(file, using: Groq(key: key, usage: usage), style: style, tone: tone, language: language, words: dictionary.load(), usage: usage)
        else { return nil }
        lastText = written.text
        let saved = addToHistory(written.text)
        // Never typed in the wrong language. It waits in History, or if that can't be opened, on the clipboard.
        if let why = written.untranslated {
            if !saved { Paster.copy(written.text) }
            written.untranslated = saved ? T("Couldn't translate: {0}. Your words are in History", why) : T("Couldn't translate: {0}. Your words were copied", why)
        }
        return written
    }

    private func finish() async {
        defer { session.done() }
        stopListening()
        bar.thinking()
        // The last tenth of a second is still on its way from the microphone.
        try? await Task.sleep(for: .milliseconds(150))
        guard let file = recorder.stop() else { bar.hide(); return }
        if writing == .translate { useRecent(language) }
        sent.append(part(file))
        let all = sent
        sent = []
        var texts: [String] = [], problem: String?, styleless: String?
        for (i, part) in all.enumerated() {
            var error: (any Error)?
            // Earlier parts get a second try, in case the connection has come back since.
            for n in 0..<(i == all.count - 1 ? 1 : 2) {
                error = nil
                do {
                    let written = try await n == 0 ? part.text.value : write(part.file, style: part.style, tone: part.tone, language: part.language)
                    if let why = written?.untranslated { problem = why } else if let written { texts.append(written.text) }
                    styleless = written?.styleless ?? styleless
                    break
                } catch let failure { error = failure }
                if !FileManager.default.fileExists(atPath: part.file.path) { break } // nothing left to read
            }
            inFlight.remove(part.file.lastPathComponent)
            guard let error else { continue }
            let kept = FileManager.default.fileExists(atPath: part.file.path)
            problem = kept ? T("{0}. Recording kept, see menu bar", Groq.friendly(error)) : Groq.friendly(error)
        }
        countFailed()
        var pasted = false
        if !texts.isEmpty {
            lastText = texts.joined(separator: " ")
            // The space means the next dictation can follow straight on.
            pasted = await Paster.insert(lastText! + " ")
        }
        if let problem { bar.flash(problem) }
        else if texts.isEmpty { bar.flash(T("Didn't hear anything")) }
        else if let styleless { bar.flash(pasted ? styleless : styleless + ". " + T("Press ⌘V to paste")) }
        else { bar.flash(pasted ? T("Pasted. If not, press ⌘V") : T("Copied. Press ⌘V to paste")) }
    }

    /// Copies rather than pastes, as you have probably moved on.
    func retry() async {
        guard key != nil else { openSetup(); return }
        guard session.beginRetry() else { return }
        defer { session.done(); countFailed() }
        bar.thinking()
        var texts: [String] = [], problem: String?
        for file in waiting {
            do {
                let written = try await write(file, style: style, tone: tone, language: language)
                if let why = written?.untranslated { problem = problem ?? why } else if let written { texts.append(written.text) }
            } catch { problem = problem ?? Groq.friendly(error) }
        }
        if !texts.isEmpty {
            lastText = texts.joined(separator: " ")
            Paster.copy(lastText!)
        }
        if let problem { bar.flash(texts.isEmpty ? problem : T("{0}. The rest was copied", problem)) }
        else { bar.flash(texts.isEmpty ? T("Didn't hear anything") : T("Copied. Press ⌘V to paste")) }
    }

    /// Failed recordings, oldest first.
    var waiting: [URL] {
        recordings.waiting.filter { !inFlight.contains($0.lastPathComponent) && $0.lastPathComponent != recorder.file?.lastPathComponent }
    }

    func countFailed() { failed = waiting.count }

    func deleteWaiting() {
        guard session.mode == .idle else { return }
        waiting.forEach(recordings.delete)
        countFailed()
    }

    /// Quitting while listening is a cancel. Quitting while thinking leaves the recording to retry.
    func quitting() { cancel() }

    // ---- the style, tone or language above the bar

    /// Picked from one of the lists.
    private func pick(_ kind: BarState.Choice.Kind, _ value: String) {
        switch kind {
        case .style: use(style: value)
        case .tone: use(tone: value)
        case .language: use(language: value)
        }
    }

    /// Tab goes round the styles, or the recent languages without reordering them.
    private func nextChoice() {
        guard session.mode == .listening, writing != .exact else { return }
        if writing == .translate { language = Choices.next(after: language, in: recent) } else { style = Choices.next(after: style, in: Choices.styles) }
        labels.changed()
        saveChoices()
        showChoice()
    }

    /// Shift + Tab goes round the tones.
    private func nextTone() {
        guard session.mode == .listening, writing == .ramble else { return }
        labels.changed()
        use(tone: Choices.next(after: tone, in: Choices.tones))
    }

    func showChoice() {
        guard session.mode == .listening, writing != .exact else { return }
        if writing == .translate {
            bar.offer([BarState.Choice(id: .language, heading: T("Translate into"), value: language, few: recent, all: sortedLanguages)],
                      hints: showHints ? [BarState.Hint(keys: .tab, does: T("language"))] : [])
        } else {
            var hints = [BarState.Hint(keys: .tab, does: T("style"))]
            if shiftTab != nil { hints.append(BarState.Hint(keys: .shiftTab, does: T("tone"))) }
            bar.offer(labels.shown ? [
                BarState.Choice(id: .style, heading: T("Write for"), value: style, few: Choices.styles),
                BarState.Choice(id: .tone, heading: T("Tone"), value: tone, few: Choices.tones),
            ] : [], hints: showHints ? hints : [])
        }
    }
}
