import RambleCore
import SwiftUI

/// The only window: setting up, and trying it out.
struct SettingsView: View {
    let dictation: Dictation
    @State private var typedKey = ""
    @State private var changingKey = false
    @State private var trial = ""

    var body: some View {
        Form {
            Section {
                keyRow
                LabeledContent {
                    if dictation.microphone == .authorized { done(T("Allowed")) } else {
                        Button(dictation.microphone == .notDetermined ? T("Allow…") : T("Open Settings…")) { Task { await dictation.allowMicrophone() } }
                    }
                } label: {
                    Text(T("Microphone"))
                    Text(T("Ramble only listens while you dictate."))
                }
            } header: { Text(T("Set up")) } footer: { note(dictation.keyNote) }

            Section {
                shortcut(T("Dictate"), T("Press it, talk, then press it again. Esc cancels."), "dictate", dictation.dictate)
                shortcut(T("Word for word"), nil, "exact", dictation.exact)
                shortcut(T("Translate"), nil, "translate", dictation.translate)
                shortcut(T("Open Ramble"), nil, "open", dictation.open)
            } header: { Text(T("Shortcuts")) } footer: { note(dictation.shortcutNote) }

            Section(T("Pasting")) {
                LabeledContent {
                    Button(T("Open Settings…")) { Paster.askPermission() }
                } label: {
                    Text(T("Paste for me (optional)"))
                    Text(Paster.asksPerApp
                        ? T("Your text is always copied, ready for ⌘V. To have Ramble paste it too, choose the apps it may control in System Settings.")
                        : T("Your text is always copied, ready for ⌘V. To have Ramble paste it too, allow it under Accessibility in System Settings."))
                }
            }

            Section(T("Writing")) {
                Picker(T("Write for"), selection: Binding(get: { dictation.style }, set: { dictation.use(style: $0) })) {
                    ForEach(Choices.styles, id: \.self) { Text(T($0)).tag($0) }
                }
                Picker(T("Translate into"), selection: Binding(get: { dictation.language }, set: { dictation.use(language: $0) })) {
                    ForEach(dictation.sortedLanguages, id: \.self) { Text(T($0)).tag($0) }
                }
            }

            Section {
                Picker(T("App language"), selection: Binding(get: { dictation.appLanguage }, set: { dictation.use(appLanguage: $0) })) {
                    ForEach(Shared.app.appLanguages, id: \.code) { Text($0.name).tag($0.code) }
                }
                Toggle(T("Open at login"), isOn: Binding(get: { dictation.openAtLogin }, set: { dictation.setOpenAtLogin($0) }))
            } footer: { note(dictation.loginNote) }

            Section(T("Try it")) {
                TextField(T("Try it"), text: $trial, prompt: Text(dictation.ready ? T("Click here, press {0} and talk", dictation.dictate.name) : T("Finish setting up first")), axis: .vertical)
                    .labelsHidden()
                    .lineLimit(3...6)
                    .disabled(!dictation.ready)
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 620) // scrolls
        .id(dictation.appLanguage) // redraws every word when it changes
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in dictation.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in dictation.stopChanging() }
    }

    @ViewBuilder private var keyRow: some View {
        if dictation.key != nil && !changingKey {
            LabeledContent(T("Groq key")) {
                HStack { done(T("Saved in Keychain")); Button(T("Change…")) { changingKey = true } }
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    SecureField(T("Groq key"), text: $typedKey, prompt: Text("gsk_…")).textFieldStyle(.roundedBorder).onSubmit(save)
                    Button(T("Save"), action: save).disabled(dictation.checkingKey)
                    if changingKey { Button(T("Keep old")) { typedKey = ""; changingKey = false } }
                }
                Text(.init(T("Ramble runs on your own free Groq key.") + " [\(T("Get a free key"))](https://console.groq.com/keys)")).font(.callout).foregroundStyle(.secondary)
            }
        }
    }

    private func save() {
        Task {
            if await dictation.save(key: typedKey) { typedKey = ""; changingKey = false }
        }
    }

    private func shortcut(_ title: String, _ detail: String?, _ name: String, _ shortcut: Shortcut) -> some View {
        LabeledContent {
            Button(dictation.changing == name ? T("Press keys") : shortcut.name) {
                if dictation.changing == name { dictation.stopChanging() } else { dictation.change(name) }
            }
            .accessibilityLabel(T("Change shortcut, now {0}", shortcut.spokenName))
        } label: {
            Text(title)
            if let detail { Text(detail) }
        }
    }

    private func done(_ text: String) -> some View {
        Label(text, systemImage: "checkmark.circle.fill").foregroundStyle(.secondary)
    }

    @ViewBuilder private func note(_ text: String?) -> some View {
        if let text { Text(text).frame(maxWidth: .infinity, alignment: .leading) }
    }
}
