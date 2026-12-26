import RambleCore
import SwiftUI

struct SettingsPage: View {
    let dictation: Dictation, place: Place
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            Text(T("Settings")).title()
            ScrollView { VStack(spacing: 0) { rows }.card() }
        }
    }

    @ViewBuilder private var rows: some View {
        Row(T("App language"), T("For this window only. Dictation and Translate stay as they are"), first: true) { Dropdown.appLanguages(dictation) }
        // A key another app has taken shows here too.
        Row(T("Shortcuts"), dictation.shortcutNotes.values.first ?? T("The keys for dictating, switching and cancelling")) {
            TextButton(text: T("Change")) { place.shortcuts = true }.accessibilityLabel(T("Change shortcuts"))
        }
        Row(T("Translate into"), T("The language Translate writes in")) { Dropdown.languages(dictation) }
        Row(T("Allow microphone"), blocked ? T("macOS is blocking it. Turn on to open the setting") : T("Only listens while you dictate")) {
            // Only macOS can turn it off again, so that opens its settings too.
            Switch(name: T("Allow microphone"), on: Binding(get: { dictation.microphone == .authorized }, set: { _ in Task { await dictation.allowMicrophone() } }))
        }
        Row(T("Paste for me (optional)"), Paster.asksPerApp
            ? T("Your text is always copied, ready for ⌘V. To have Ramble paste it too, choose the apps it may control in System Settings.")
            : T("Your text is always copied, ready for ⌘V. To have Ramble paste it too, allow it under Accessibility in System Settings.")) {
            TextButton(text: T("Open Settings…")) { Paster.askPermission() }
        }
        Row(T("Groq key"), T("Saved in Keychain and only ever sent to Groq")) {
            TextButton(text: T("Change")) { place.setUp(1, changingKey: true) }.accessibilityLabel(T("Change Groq key"))
        }
        Row(T("Storage folder"), (dictation.folder.path as NSString).abbreviatingWithTildeInPath) {
            TextButton(text: T("Open")) {
                try? FileManager.default.createDirectory(at: dictation.folder, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
                NSWorkspace.shared.open(dictation.folder)
            }
            .accessibilityLabel(T("Open storage folder"))
        }
        Row(T("Open at login"), dictation.loginNote) {
            Switch(name: T("Open at login"), on: Binding(get: { dictation.openAtLogin }, set: { dictation.setOpenAtLogin($0) }))
        }
        Row(T("Setup guide"), T("How Ramble works, and how to get a key")) {
            TextButton(text: T("Open")) { place.setUp(0) }.accessibilityLabel(T("Open setup guide"))
        }
        Row(T("Check for updates"), T("Asks GitHub once a day. Nothing about you is sent")) {
            Switch(name: T("Check for updates"), on: Binding(get: { dictation.checkUpdates }, set: { dictation.setCheckUpdates($0) }))
        }
        Row("Ramble", T("Version {0}", Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "")) {
            TextButton(text: T("See releases")) { openURL(URL(string: "https://github.com/JakeLoomi/Ramble/releases")!) }
        }
    }

    private var blocked: Bool { dictation.microphone == .denied || dictation.microphone == .restricted }
}

/// Every shortcut, opened from Settings.
struct ShortcutsPage: View {
    let dictation: Dictation, place: Place

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 12) {
                Text(T("Shortcuts")).title()
                Spacer(minLength: 0)
                TextButton(text: T("Back")) { place.shortcuts = false }
            }
            ScrollView { VStack(spacing: 0) { rows }.card() }
        }
    }

    @ViewBuilder private var rows: some View {
        shortcut("Ramble", T("Turns messy thoughts into something structured"), "dictate", dictation.dictate, first: true)
        shortcut("Word for word", T("Types exactly what you say, minus the ums"), "exact", dictation.exact)
        shortcut("Translate", T("Types what you say in {0}", into), "translate", dictation.translate)
        // These are only taken while listening, and can't be changed.
        Row(T("Next style"), T("Changes the style or language while you talk")) { Keycaps(shortcut: .tab) }
        Row(T("Next tone"), T("Changes the tone while you talk")) { Keycaps(shortcut: .shiftTab) }
        Row(T("Cancel"), T("Throws away what you're saying")) { Keycaps(shortcut: .escape) }
        shortcut("Open Ramble", T("Brings this window up from anywhere"), "open", dictation.open)
        Row(T("Show shortcuts while recording"), T("A small reminder under the bar")) {
            Switch(name: T("Show shortcuts while recording"), on: Binding(get: { dictation.showHints }, set: { dictation.setShowHints($0) }))
        }
        Row(T("Show style and tone while recording"), T("When hidden, changing one shows them for that recording")) {
            Switch(name: T("Show style and tone while recording"), on: Binding(get: { dictation.labels.always }, set: { dictation.setShowLabels($0) }))
        }
    }

    /// Spanish, French and Portuguese write language names in lower case mid-sentence.
    private var into: String {
        let name = T(dictation.language)
        return ["en", "de"].contains(dictation.appLanguage) ? name : name.lowercased(with: L.locale)
    }

    private func shortcut(_ title: String, _ detail: String, _ name: String, _ keys: Shortcut, first: Bool = false) -> some View {
        Row(T(title), dictation.shortcutNotes[name] ?? detail, first: first) { ShortcutButton(dictation: dictation, title: title, name: name, shortcut: keys) }
    }
}

/// A setting: what it is on the left, what changes it on the right, and a line above all but the first.
private struct Row<Control: View>: View {
    let title: String, detail: String?, first: Bool, control: Control

    init(_ title: String, _ detail: String?, first: Bool = false, @ViewBuilder control: () -> Control) {
        (self.title, self.detail, self.first, self.control) = (title, detail, first, control())
    }

    var body: some View {
        if !first { Color.shared("Line").frame(height: 1).padding(.leading, 16) }
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.semibold)
                if let detail { Text(detail).note() }
            }
            Spacer(minLength: 0)
            control
        }
        .padding(.horizontal, 16).padding(.vertical, 14)
    }
}
