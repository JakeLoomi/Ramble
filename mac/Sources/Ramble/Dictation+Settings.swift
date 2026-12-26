import AVFoundation
import AppKit
import RambleCore
import ServiceManagement

/// Setting up, choices, shortcuts and what is saved.
extension Dictation {
    // ---- setting up

    func refresh() {
        let now = AVCaptureDevice.authorizationStatus(for: .audio)
        if now != microphone { microphone = now }
        let login = SMAppService.mainApp.status == .enabled
        if login != openAtLogin { openAtLogin = login }
    }

    func allowMicrophone() async {
        if microphone == .notDetermined { _ = await AVCaptureDevice.requestAccess(for: .audio) } else { Paster.openSettings("Privacy_Microphone") }
        refresh()
    }

    /// True once Groq has accepted it and it is saved.
    func save(key typed: String) async -> Bool {
        let typed = typed.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !typed.isEmpty else { keyNote = T("Paste your key first."); return false }
        checkingKey = true
        defer { checkingKey = false }
        keyNote = nil
        do {
            try await Groq(key: typed).checkKey()
            try Keychain.save(typed)
            if key != typed { usage.forgetLimits(); reloadFigures() }
            key = typed
            return true
        } catch {
            keyNote = T("{0}. Not saved.", Groq.friendly(error))
            return false
        }
    }

    func setOpenAtLogin(_ on: Bool) {
        loginNote = nil
        do {
            if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
        } catch { loginNote = error.localizedDescription }
        // macOS may want it switched on in System Settings as well.
        if on && SMAppService.mainApp.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
        refresh()
    }

    // ---- choices

    func loadChoices() {
        let saved = UserDefaults.standard
        let app = saved.string(forKey: "appLanguage")
        appLanguage = Shared.app.appLanguages.contains { $0.code == app } ? app! : L.standard()
        L.code = appLanguage
        (style, tone) = Choices.saved(style: saved.string(forKey: "style"), tone: saved.string(forKey: "tone"))
        showHints = saved.object(forKey: "showHints") as? Bool ?? true
        checkUpdates = saved.object(forKey: "checkUpdates") as? Bool ?? true
        updates = Updates(next: saved.object(forKey: "updateNext"), latest: saved.object(forKey: "latestVersion"))
        labels.always = saved.object(forKey: "showLabels") as? Bool ?? true
        if let l = saved.string(forKey: "language"), Choices.languages.contains(l) { language = l }
        recent = Choices.recent(used: saved.stringArray(forKey: "recent") ?? [], chosen: language)
        dictate = shortcut("dictate") ?? .dictate
        exact = shortcut("exact") ?? .exact
        translate = shortcut("translate") ?? .translate
        open = shortcut("open") ?? .open
        refresh()
    }

    func saveChoices() {
        let saved = UserDefaults.standard
        saved.set(style, forKey: "style")
        saved.set(tone, forKey: "tone")
        saved.set(showHints, forKey: "showHints")
        saved.set(labels.always, forKey: "showLabels")
        saved.set(language, forKey: "language")
        saved.set(recent, forKey: "recent")
    }

    func use(style: String) {
        self.style = style
        saveChoices()
        showChoice()
    }

    func use(tone: String) {
        self.tone = tone
        saveChoices()
        showChoice()
    }

    func setShowHints(_ on: Bool) {
        showHints = on
        saveChoices()
        showChoice()
    }

    func setShowLabels(_ on: Bool) {
        labels.always = on
        saveChoices()
        showChoice()
    }

    func use(language: String) {
        self.language = language
        useRecent(language)
        showChoice()
    }

    func useRecent(_ language: String) {
        recent = Choices.used(language, recent: recent)
        saveChoices()
    }

    /// Translate's languages in the order the app language puts them.
    var sortedLanguages: [String] { Choices.languages.sorted { T($0).compare(T($1), locale: L.locale) == .orderedAscending } }

    /// For the app's own words. Dictation and Translate stay as they are.
    func use(appLanguage code: String) {
        L.code = code
        UserDefaults.standard.set(code, forKey: "appLanguage")
        keyNote = nil
        loginNote = nil
        if changing == nil { listenForShortcuts() } // so its note is in the new language
        appLanguage = code
        showChoice() // the bar too, if it is up
        reload()
    }

    // ---- updates

    /// The newer version to offer, if there is one.
    var newVersion: String? { updates.ready(on: checkUpdates, current: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String) }

    func setCheckUpdates(_ on: Bool) {
        checkUpdates = on
        UserDefaults.standard.set(on, forKey: "checkUpdates")
        updates.next = .distantPast // switched on, it asks straight away
        Task { await checkForUpdate() }
    }

    func checkForUpdate() async {
        guard !checking, updates.due(on: checkUpdates) else { return }
        checking = true
        defer { checking = false }
        let answer = await Updates.ask()
        updates = updates.after(answer)
        UserDefaults.standard.set(updates.next, forKey: "updateNext")
        UserDefaults.standard.set(updates.latest, forKey: "latestVersion")
    }

    // ---- History, dictionary and usage

    /// Reads what is saved. A window calls this as it opens.
    func reload() {
        do {
            history = try pastDictations.load()
            historyProblem = nil
        } catch {
            history = []
            historyProblem = T("Your history can't be opened right now")
        }
        words = dictionary.load()
        reloadFigures()
        countFailed()
    }

    func reloadFigures() { figures = usage.figures() }

    /// False if it couldn't be kept. That never stops your words being inserted.
    func addToHistory(_ text: String) -> Bool {
        do {
            try pastDictations.add(text)
            history = try pastDictations.load()
            historyProblem = nil
            return true
        } catch {
            return false
        }
    }

    func clearHistory() {
        do {
            try pastDictations.clear()
            history = []
            lastText = nil
            historyProblem = nil
        } catch { historyProblem = error.localizedDescription }
    }

    func copy(_ text: String) { Paster.copy(text) }

    /// False if it couldn't be saved.
    func add(word: String) -> Bool { save(words: Words.adding(word, to: dictionary.load())) }

    func remove(word: String) { _ = save(words: dictionary.load().filter { $0 != word }) }

    private func save(words new: [String]) -> Bool {
        do {
            try dictionary.save(new)
            words = new
            return true
        } catch {
            let alert = NSAlert()
            alert.messageText = T("Your dictionary wasn't saved: {0}", error.localizedDescription)
            alert.runModal()
            return false
        }
    }

    // ---- shortcuts

    private func shortcut(_ name: String) -> Shortcut? {
        UserDefaults.standard.data(forKey: name).flatMap { try? JSONDecoder().decode(Shortcut.self, from: $0) }
    }

    private var shortcuts: [(name: String, keys: Shortcut)] {
        [("dictate", dictate), ("exact", exact), ("translate", translate), ("open", open)]
    }

    func listenForShortcuts() {
        hotKeys.forEach(HotKeys.remove)
        hotKeys = [
            HotKeys.add(dictate) { [unowned self] in toggle(.ramble) },
            HotKeys.add(exact) { [unowned self] in toggle(.exact) },
            HotKeys.add(translate) { [unowned self] in toggle(.translate) },
            HotKeys.add(open) { [unowned self] in openWindow() },
        ]
        shortcutNotes = [:]
        for (id, shortcut) in zip(hotKeys, shortcuts) where id == nil {
            shortcutNotes[shortcut.name] = T("Another app is using {0}. Pick something else", shortcut.keys.name)
        }
    }

    /// Waits for new keys in Ramble's own window, which needs no permission.
    func change(_ name: String) {
        guard session.mode == .idle else { return }
        stopChanging()
        hotKeys.forEach(HotKeys.remove) // so the current ones can be pressed again
        hotKeys = []
        changing = name
        shortcutNotes = [name: T("Press your new shortcut, or Esc to keep the old one")]
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [unowned self] event in
            let picked = Shortcut(event)
            MainActor.assumeIsolated { take(picked) }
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

    private func take(_ picked: Shortcut) {
        guard let name = changing else { return }
        if picked == .escape { stopChanging(); return }
        if !picked.isSafe { shortcutNotes[name] = T("Include Control or Command, so it doesn't get in the way of typing"); return }
        if shortcuts.contains(where: { $0.name != name && $0.keys == picked }) { shortcutNotes[name] = T("That overlaps another Ramble shortcut. Pick something else"); return }
        switch name {
        case "dictate": dictate = picked
        case "exact": exact = picked
        case "translate": translate = picked
        default: open = picked
        }
        UserDefaults.standard.set(try? JSONEncoder().encode(picked), forKey: name)
        stopChanging()
    }
}
