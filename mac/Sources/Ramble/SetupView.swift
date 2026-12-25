import RambleCore
import SwiftUI

/// Setting up: how it works and the microphone, the key, then the shortcuts and a try.
struct SetupView: View {
    let dictation: Dictation, place: Place, step: Int
    @State private var typedKey = ""
    @State private var trial = ""
    @FocusState private var typingKey: Bool
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(spacing: 0) {
            steps
            Progress(name: T("Setup progress"), value: Double(step + 1) / 3, height: 3)
            GeometryReader { space in
                HStack(spacing: 0) {
                    left.padding(EdgeInsets(top: 24, leading: 40, bottom: 32, trailing: 40)).frame(width: space.size.width * 0.55)
                    right.padding(32).frame(width: space.size.width * 0.45).frame(maxHeight: .infinity).background(Color.shared("Card"))
                }
            }
        }
        .onChange(of: note) { AccessibilityNotification.Announcement(note).post() }
        .onChange(of: step, initial: true) { typedKey = ""; typingKey = step == 1 }
        // A new entry means the dictation worked, even if it says the same as the last one.
        .onChange(of: dictation.history.first?.id) { if step == 2 { place.tested = true } }
    }

    private var steps: some View {
        HStack(spacing: 20) {
            ForEach(Array(["How it works", "Groq key", "Try it"].enumerated()), id: \.offset) { i, name in
                if i > 0 { Image(systemName: "chevron.right").font(.system(size: 10)).foregroundStyle(Color.shared("Quiet")).accessibilityHidden(true) }
                Text(T(name)).font(.system(size: 13, weight: .semibold)).opacity(i == step ? 1 : 0.5)
                    .accessibilityAddTraits(i == step ? .isSelected : [])
            }
        }
        .padding(.top, 12).padding(.bottom, 16)
    }

    private var left: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                if step > 0 || dictation.ready {
                    TextButton(text: step == 0 || place.changingKey ? T("Close") : T("Back"), style: .bare) {
                        place.setUp(step == 0 || place.changingKey ? nil : step - 1)
                    }
                    .padding(.leading, -14)
                }
                Spacer(minLength: 0)
                if step == 0 {
                    Text(T("App language")).note()
                    Dropdown.appLanguages(dictation, width: 140)
                }
            }
            .frame(height: 36)
            Centred {
                VStack(alignment: .leading, spacing: 0) {
                    Text(title).title()
                    Text(note).note(15).padding(.top, 12).padding(.bottom, 24)
                    if step == 1 { keyEntry }
                    if step == 2 { shortcuts }
                }
            }
            .padding(.vertical, 12)
            TextButton(text: next, style: .primary, height: 42, padding: 20, minWidth: 132) { Task { await goOn() } }
                .disabled(dictation.checkingKey)
        }
    }

    @ViewBuilder private var right: some View {
        switch step {
        case 0:
            Numbered(steps: [
                T("Click into any box, such as an email, press {0} and talk.", dictation.dictate.name),
                T("Press {0} again, or click the tick. Your words are tidied up and copied, ready for ⌘V.", dictation.dictate.name),
                T("Changed your mind? Press {0} or click the cross.", Shortcut.escape.name),
                T("Press {0} to bring Ramble up from anywhere.", dictation.open.name),
            ])
        case 1:
            Numbered(steps: [
                T("Click Get a free key. Groq opens in your browser."),
                T("Sign in, or create a free account. No card needed."),
                T("Click Create API Key and call it Ramble."),
                T("Copy the key straight away. Groq only shows it once."),
                T("Paste it here and click Save key."),
            ])
        default:
            TrialBox(text: $trial, hint: T("Say: \"Let's have a meeting Thursday. Actually no, I'm busy Thursday, let's do Friday.\""), fill: "Raised", focusFirst: true)
                .frame(height: 220)
        }
    }

    private var keyEntry: some View {
        VStack(alignment: .leading, spacing: 12) {
            TextButton(text: T("Get a free key")) { openURL(URL(string: "https://console.groq.com/keys")!) }
            SecureField(T("Groq key"), text: $typedKey, prompt: Text(verbatim: ""))
                .textFieldStyle(.plain).tint(.white).focused($typingKey).onSubmit { Task { await goOn() } }
                .padding(.horizontal, 15).frame(height: 42).field(focused: typingKey)
        }
    }

    private var shortcuts: some View {
        VStack(spacing: 0) {
            shortcut("Ramble") { ShortcutButton(dictation: dictation, title: "Ramble", name: "dictate", shortcut: dictation.dictate) }
            shortcut("Word for word") { ShortcutButton(dictation: dictation, title: "Word for word", name: "exact", shortcut: dictation.exact) }
            shortcut("Translate") { ShortcutButton(dictation: dictation, title: "Translate", name: "translate", shortcut: dictation.translate) }
            shortcut("Cancel") { Keycaps(shortcut: .escape) }
            shortcut("Open Ramble") { ShortcutButton(dictation: dictation, title: "Open Ramble", name: "open", shortcut: dictation.open) }
        }
        .padding(.vertical, 6)
        .card()
    }

    private func shortcut(_ title: String, @ViewBuilder keys: () -> some View) -> some View {
        HStack(spacing: 12) {
            Text(T(title)).fontWeight(.semibold)
            Spacer(minLength: 0)
            keys()
        }
        .padding(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 10))
    }

    // ---- what it says, and where it goes next

    private var allowed: Bool { dictation.microphone == .authorized }
    private var canAsk: Bool { dictation.microphone == .notDetermined }
    /// The key already saved will do.
    private var keepsKey: Bool { dictation.key != nil && typedKey.isEmpty && !place.changingKey }

    private var title: String {
        switch step {
        case 0: T("How Ramble works")
        case 1: T("Add your free Groq key")
        default: place.tested ? T("That's it") : T("Pick your keys and try it")
        }
    }

    private var note: String {
        switch step {
        case 0: allowed || canAsk ? T("Talk instead of typing, in any app. Ramble only listens while you dictate.")
            : T("macOS is blocking your microphone. Turn it on for Ramble in System Settings, then come back.")
        case 1: dictation.checkingKey ? T("Checking...") : dictation.keyNote ?? T("It turns your speech into text. It is saved in Keychain and only ever sent to Groq.")
        default: dictation.changing.flatMap { dictation.shortcutNotes[$0] } ?? dictation.shortcutNotes.values.first
            ?? (place.tested ? T("Press {0} in any app and talk. You can change these keys in Settings, under Shortcuts.", dictation.dictate.name)
                : T("Click any keys to change them. Then press {0}, read out the line in the box, and press it again.", dictation.dictate.name))
        }
    }

    private var next: String {
        switch step {
        case 0: allowed ? T("Continue") : canAsk ? T("Allow microphone") : T("Open Settings…")
        case 1: keepsKey ? T("Continue") : T("Save key")
        default: place.tested ? T("Done") : T("Skip the test")
        }
    }

    private func goOn() async {
        switch step {
        case 0:
            if !allowed { await dictation.allowMicrophone() }
            if allowed { place.setUp(1) }
        case 1:
            guard !dictation.checkingKey else { return }
            if keepsKey { place.setUp(2) } else {
                let changing = place.changingKey
                // They may have gone back while Groq was answering.
                if await dictation.save(key: typedKey), place.step == 1 { place.setUp(changing ? nil : 2) }
            }
        default:
            place.page = .home
            place.setUp(nil)
        }
    }
}

/// In the middle, or scrolling when there isn't room.
private struct Centred<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        GeometryReader { space in
            ScrollView {
                content.padding(4).frame(maxWidth: .infinity, minHeight: space.size.height, alignment: .leading)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
        .padding(.horizontal, -4) // room for the ring around a button
    }
}

private struct Numbered: View {
    let steps: [String]

    var body: some View {
        Centred {
            VStack(alignment: .leading, spacing: 18) {
                ForEach(Array(steps.enumerated()), id: \.offset) { i, step in
                    HStack(alignment: .top, spacing: 14) {
                        Text("\(i + 1)").fontWeight(.semibold).frame(width: 28, height: 28).background(Color.shared("Hover"), in: .circle)
                        Text(step).lineSpacing(3).fixedSize(horizontal: false, vertical: true).frame(minHeight: 28)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }
}
