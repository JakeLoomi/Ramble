import RambleCore
import SwiftUI

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let dictation = Dictation()
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private lazy var window: NSWindow = {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(dictation: dictation)))
        window.title = "Ramble"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.isReleasedWhenClosed = false
        window.center()
        return window
    }()

    func applicationDidFinishLaunching(_ notification: Notification) {
        let icon = Bundle.main.url(forResource: "MenuIcon", withExtension: "svg").flatMap(NSImage.init(contentsOf:))
            ?? NSImage(systemSymbolName: "waveform", accessibilityDescription: nil)
        icon?.size = NSSize(width: 18, height: 18)
        icon?.isTemplate = true
        icon?.accessibilityDescription = "Ramble"
        status.button?.image = icon
        let menu = NSMenu()
        menu.autoenablesItems = false
        menu.delegate = self
        status.menu = menu
        NSApp.mainMenu = Self.mainMenu()

        dictation.openWindow = { [unowned self] in open() }
        if !dictation.ready { open() }
    }

    func applicationWillTerminate(_ notification: Notification) { dictation.quitting() }

    /// Opening Ramble again, from Finder say.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        open()
        return false
    }

    @objc private func open() {
        dictation.refresh()
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    // ---- the menu bar icon

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func add(_ title: String, _ action: Selector, enabled: Bool = true) {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
            item.target = self
            item.isEnabled = enabled
            menu.addItem(item)
        }
        let idle = dictation.session.mode == .idle, waiting = dictation.recordings.waiting.count
        if dictation.session.mode == .listening {
            add("Finish", #selector(toggle))
            add("Cancel", #selector(cancel))
        } else {
            add("Start dictating (\(dictation.dictate.name))", #selector(toggle), enabled: idle)
        }
        add("Copy last text", #selector(copyLast), enabled: dictation.lastText != nil)
        if waiting > 0 && idle {
            menu.addItem(.separator())
            add(waiting == 1 ? "Copy text from failed recording" : "Copy text from \(waiting) failed recordings", #selector(retry))
            add(waiting == 1 ? "Delete failed recording…" : "Delete failed recordings…", #selector(deleteWaiting))
        }
        menu.addItem(.separator())
        add("Open Ramble (\(dictation.open.name))", #selector(open))
        add("Quit Ramble", #selector(quit))
    }

    @objc private func toggle() { dictation.toggle() }
    @objc private func cancel() { dictation.cancel() }
    @objc private func copyLast() { dictation.lastText.map(Paster.copy) }
    @objc private func retry() { Task { await dictation.retry() } }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func deleteWaiting() {
        let alert = NSAlert()
        alert.messageText = "Delete failed recordings?"
        alert.informativeText = "Ramble couldn't turn these into text. Once deleted, what you said can't be recovered."
        alert.addButton(withTitle: "Delete").hasDestructiveAction = true
        alert.addButton(withTitle: "Keep")
        NSApp.activate(ignoringOtherApps: true)
        if alert.runModal() == .alertFirstButtonReturn { dictation.deleteWaiting() }
    }

    /// Never seen, as Ramble has no menus of its own, but Command-V and friends in its window need it.
    private static func mainMenu() -> NSMenu {
        let main = NSMenu(), app = NSMenu(), edit = NSMenu(title: "Edit")
        app.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        app.addItem(withTitle: "Quit Ramble", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        edit.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        edit.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        for menu in [app, edit] {
            let item = NSMenuItem()
            item.submenu = menu
            main.addItem(item)
        }
        return main
    }
}
