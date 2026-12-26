import RambleCore
import SwiftUI

@MainActor final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let dictation = Dictation()
    private let place = Place()
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private lazy var window: NSWindow = {
        let window = NSWindow(contentRect: .zero, styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: true)
        let content = NSHostingView(rootView: MainView(dictation: dictation, place: place))
        content.sizingOptions = [] // the window decides
        window.contentView = content
        window.title = "Ramble"
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(.shared("Back"))
        window.titlebarAppearsTransparent = true
        window.minSize = NSSize(width: 780, height: 540)
        window.setFrame(NSRect(x: 0, y: 0, width: 940, height: min(680, NSScreen.main?.visibleFrame.height ?? 680)), display: false)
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
        dictation.openSetup = { [unowned self] in
            if place.step == nil { place.setUp(dictation.microphone == .authorized ? 1 : 0) }
            open()
        }
        if !dictation.ready { dictation.openSetup() }
        // A minute after starting, then whenever a day has passed.
        Task {
            while (try? await Task.sleep(for: .seconds(60))) != nil { await dictation.checkForUpdate() }
        }
    }

    func applicationWillTerminate(_ notification: Notification) { dictation.quitting() }

    /// Opening Ramble again, from Finder say.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows: Bool) -> Bool {
        open()
        return false
    }

    @objc private func open() {
        dictation.refresh()
        dictation.reload()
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
        let idle = dictation.session.mode == .idle, waiting = dictation.waiting.count
        if dictation.session.mode == .listening {
            add(T("Finish"), #selector(toggle))
            add(T("Cancel"), #selector(cancel))
        } else {
            add(T("Start dictating ({0})", dictation.dictate.name), #selector(toggle), enabled: idle)
        }
        add(T("Copy last text"), #selector(copyLast), enabled: dictation.lastText != nil)
        if waiting > 0 && idle {
            menu.addItem(.separator())
            add(waiting == 1 ? T("Copy text from failed recording") : T("Copy text from {0} failed recordings", waiting), #selector(retry))
            add(waiting == 1 ? T("Delete failed recording…") : T("Delete failed recordings…"), #selector(deleteWaiting))
        }
        menu.addItem(.separator())
        add(T("Open Ramble ({0})", dictation.open.name), #selector(open))
        add(T("Quit Ramble"), #selector(quit))
    }

    @objc private func toggle() { dictation.toggle() }
    @objc private func cancel() { dictation.cancel() }
    @objc private func copyLast() { dictation.lastText.map(Paster.copy) }
    @objc private func retry() { Task { await dictation.retry() } }
    @objc private func quit() { NSApp.terminate(nil) }

    @objc private func deleteWaiting() {
        let alert = NSAlert()
        alert.messageText = T("Delete failed recordings?")
        alert.informativeText = T("Ramble couldn't turn these into text. Once deleted, what you said can't be recovered.")
        alert.addButton(withTitle: T("Delete")).hasDestructiveAction = true
        alert.addButton(withTitle: T("Keep"))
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
