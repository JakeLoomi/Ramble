import AVFoundation
import AppKit
import RambleCore

/// Everything Ramble does, from the shortcut to the text.
@MainActor @Observable final class Dictation {
    private(set) var session = Session()
    private(set) var key: String?
    private(set) var microphone = AVCaptureDevice.authorizationStatus(for: .audio)
    private(set) var lastText: String?
    private(set) var dictate = Shortcut.dictate
    private(set) var open = Shortcut.open
    /// Which shortcut is waiting for new keys, if any.
    private(set) var changing: String?
    /// Anything to say about the shortcuts or the key.
    private(set) var shortcutNote: String?
    private(set) var keyNote: String?
    private(set) var checkingKey = false

    @ObservationIgnored var openWindow: () -> Void = {}
    @ObservationIgnored private let recorder = Recorder()
    @ObservationIgnored let recordings = Recordings(folder: .applicationSupportDirectory.appending(path: "Ramble/Recordings"))
    @ObservationIgnored private lazy var bar = Bar(cancel: { [unowned self] in cancel() }, finish: { [unowned self] in if session.mode == .listening { toggle() } })
    @ObservationIgnored private var hotKeys: [UInt32?] = []
    @ObservationIgnored private var escape: UInt32?
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var monitor: Any?

    var ready: Bool { key != nil && microphone == .authorized }

    init() {
        do { key = try Keychain.load() } catch { keyNote = error.localizedDescription }
        dictate = saved("dictate") ?? .dictate
        open = saved("open") ?? .open
        recorder.onStopped = { [weak self] in if self?.session.mode == .listening { self?.toggle() } }
        listenForShortcuts()
    }

    // ---- dictating

    /// The shortcut, the menu and the bar's tick all come here.
    func toggle() {
        refresh()
        guard ready || session.mode != .idle else { openWindow(); return }
        switch session.pressed() {
        case .start: start()
        case .finish: Task { await finish() }
        case .cancel, .none: break
        }
    }

    private func start() {
        do {
            guard recorder.start(try recordings.newFile()) else { throw GroqError(message: "No microphone found") }
        } catch {
            _ = session.cancelled()
            bar.flash(error.localizedDescription)
            return
        }
        escape = HotKeys.add(.escape) { [unowned self] in cancel() } // only while listening, so Esc is normal the rest of the time
        bar.listening()
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.tick() } }
        RunLoop.main.add(timer, forMode: .common) // keeps going while a menu is open
        self.timer = timer
    }

    private func tick() {
        guard session.mode == .listening else { return }
        bar.push(recorder.level)
        let notice = TimeLimit.notice(after: recorder.seconds)
        if bar.state.notice != notice { bar.state.notice = notice }
        if recorder.seconds >= TimeLimit.seconds { toggle() }
    }

    private func stopListening() -> URL? {
        timer?.invalidate()
        timer = nil
        HotKeys.remove(escape)
        escape = nil
        return recorder.stop()
    }

    func cancel() {
        guard session.cancelled() == .cancel else { return }
        if let file = stopListening() { recordings.delete(file) }
        bar.hide()
    }

    private func finish() async {
        defer { session.done() }
        guard let file = stopListening(), let key else { return }
        bar.thinking()
        do {
            guard let text = try await recordings.text(from: file, using: Groq(key: key)) else {
                bar.flash("Didn't hear anything")
                return
            }
            lastText = text
            // The space means the next dictation can follow straight on.
            bar.flash(await Paster.insert(text + " ") ? "Pasted. If not, press ⌘V" : "Copied. Press ⌘V to paste")
        } catch {
            let kept = FileManager.default.fileExists(atPath: file.path)
            bar.flash(Groq.friendly(error) + (kept ? ". Recording kept, see menu bar" : ""))
        }
    }

    /// Copies rather than pastes, as you have probably moved on.
    func retry() async {
        guard let key else { openWindow(); return }
        guard session.beginRetry() else { return }
        defer { session.done() }
        bar.thinking()
        let (texts, problem) = await recordings.retryAll(using: Groq(key: key))
        if !texts.isEmpty {
            lastText = texts.joined(separator: "\n\n")
            Paster.copy(lastText!)
        }
        switch (texts.isEmpty, problem) {
        case (_, let problem?): bar.flash(Groq.friendly(problem) + (texts.isEmpty ? "" : ". The rest was copied"))
        case (true, nil): bar.flash("Didn't hear anything")
        case (false, nil): bar.flash("Copied. Press ⌘V to paste")
        }
    }

    func deleteWaiting() {
        guard session.mode == .idle else { return }
        recordings.waiting.forEach(recordings.delete)
    }

    /// Quitting while listening is a cancel. Quitting while thinking leaves the recording to retry.
    func quitting() { cancel() }

    // ---- setting up

    func refresh() {
        let now = AVCaptureDevice.authorizationStatus(for: .audio)
        if now != microphone { microphone = now }
    }

    func allowMicrophone() async {
        if microphone == .notDetermined { _ = await AVCaptureDevice.requestAccess(for: .audio) } else { Paster.openSettings("Privacy_Microphone") }
        refresh()
    }

    /// True once Groq has accepted it and it is saved.
    func save(key typed: String) async -> Bool {
        let typed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typed.isEmpty else { keyNote = "Paste your key first"; return false }
        checkingKey = true
        defer { checkingKey = false }
        keyNote = nil
        do {
            try await Groq(key: typed).checkKey()
            try Keychain.save(typed)
            key = typed
            return true
        } catch {
            keyNote = Groq.friendly(error) + ". Not saved"
            return false
        }
    }

    // ---- shortcuts

    private func saved(_ name: String) -> Shortcut? {
        UserDefaults.standard.data(forKey: name).flatMap { try? JSONDecoder().decode(Shortcut.self, from: $0) }
    }

    private func listenForShortcuts() {
        hotKeys.forEach(HotKeys.remove)
        hotKeys = [HotKeys.add(dictate) { [unowned self] in toggle() }, HotKeys.add(open) { [unowned self] in openWindow() }]
        let refused = zip(hotKeys, [dictate, open]).filter { $0.0 == nil }.map(\.1.name)
        shortcutNote = refused.isEmpty ? nil : "Another app is using \(refused.joined(separator: " and ")). Pick something else"
    }

    /// Waits for new keys in Ramble's own window, which needs no permission.
    func change(_ name: String) {
        guard session.mode == .idle else { return }
        stopChanging()
        hotKeys.forEach(HotKeys.remove) // so the current ones can be pressed again
        hotKeys = []
        changing = name
        shortcutNote = "Press your new shortcut, or Esc to keep the old one"
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [unowned self] event in
            let picked = Shortcut(event)
            MainActor.assumeIsolated { use(picked) }
            return nil
        }
    }

    func stopChanging() {
        guard changing != nil else { return }
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        changing = nil
        listenForShortcuts()
    }

    private func use(_ picked: Shortcut) {
        guard let name = changing else { return }
        if picked == .escape { stopChanging(); return }
        if !picked.isSafe { shortcutNote = "Include Control or Command, so it doesn't get in the way of typing"; return }
        if picked == (name == "dictate" ? open : dictate) { shortcutNote = "Ramble already uses that. Pick something else"; return }
        if name == "dictate" { dictate = picked } else { open = picked }
        UserDefaults.standard.set(try? JSONEncoder().encode(picked), forKey: name)
        stopChanging()
    }
}
