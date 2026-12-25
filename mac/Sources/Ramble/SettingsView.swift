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
                    if dictation.microphone == .authorized { done("Allowed") } else {
                        Button(dictation.microphone == .notDetermined ? "Allow…" : "Open Settings…") { Task { await dictation.allowMicrophone() } }
                    }
                } label: {
                    Text("Microphone")
                    Text("Ramble only listens while you dictate.")
                }
            } header: { Text("Set up") } footer: { note(dictation.keyNote) }

            Section {
                shortcut("Dictate", "Press it, talk, then press it again. Esc cancels.", "dictate", dictation.dictate)
                shortcut("Open Ramble", nil, "open", dictation.open)
            } header: { Text("Shortcuts") } footer: { note(dictation.shortcutNote) }

            Section("Pasting") {
                LabeledContent {
                    Button("Open Settings…") { Paster.askPermission() }
                } label: {
                    Text("Paste for me (optional)")
                    Text(Paster.asksPerApp
                        ? "Your text is always copied, ready for ⌘V. To have Ramble paste it too, choose the apps it may control in System Settings."
                        : "Your text is always copied, ready for ⌘V. To have Ramble paste it too, allow it under Accessibility in System Settings.")
                }
            }

            Section("Try it") {
                TextField("Try it", text: $trial, prompt: Text(dictation.ready ? "Click here, press \(dictation.dictate.name) and talk" : "Finish setting up first"), axis: .vertical)
                    .labelsHidden()
                    .lineLimit(3...6)
                    .disabled(!dictation.ready)
            }
        }
        .formStyle(.grouped)
        .frame(width: 500)
        .fixedSize(horizontal: false, vertical: true)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in dictation.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in dictation.stopChanging() }
    }

    @ViewBuilder private var keyRow: some View {
        if dictation.key != nil && !changingKey {
            LabeledContent("Groq key") {
                HStack { done("Saved in Keychain"); Button("Change…") { changingKey = true } }
            }
        } else {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    SecureField("Groq key", text: $typedKey, prompt: Text("gsk_…")).textFieldStyle(.roundedBorder).onSubmit(save)
                    Button("Save", action: save).disabled(dictation.checkingKey)
                    if changingKey { Button("Keep old") { typedKey = ""; changingKey = false } }
                }
                Text("Ramble runs on your own free Groq key. [Get a key](https://console.groq.com/keys)").font(.callout).foregroundStyle(.secondary)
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
            Button(dictation.changing == name ? "Press keys" : shortcut.name) {
                if dictation.changing == name { dictation.stopChanging() } else { dictation.change(name) }
            }
            .accessibilityLabel("Change shortcut, now \(shortcut.spokenName)")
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
