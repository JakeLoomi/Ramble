import RambleCore
import SwiftUI

struct HomePage: View {
    let dictation: Dictation
    @Bindable var place: Place

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(dictation.ready ? T("Press {0} and talk", dictation.dictate.name) : T("Microphone is off")).title()
            Text(dictation.ready
                ? T("Press it again and your words are copied, ready for ⌘V. {0} cancels.\nUse {1} to keep it word for word, or {2} to translate.", Shortcut.escape.name, dictation.exact.name, dictation.translate.name)
                : T("Turn it on in Settings to start talking."))
                .note(14).padding(.bottom, 4)
            stats
            choices
            TrialBox(text: $place.trial, hint: T("Click here and try it. Say: \"Let's have a meeting Thursday. Actually no, I'm busy Thursday, let's do Friday.\""))
        }
    }

    private var stats: some View {
        let figures = dictation.figures
        return HStack(spacing: 6) {
            stat(figures.words.formatted(.number.locale(L.locale)), T("words dictated"))
            stat(Usage.duration(figures.secondsSaved), T("saved by not typing"))
            stat(figures.wordsAMinute.formatted(.number.locale(L.locale)), T("words a minute"))
            stat(Usage.duration(figures.seconds), T("spent talking"))
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func stat(_ value: String, _ name: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value).stat(20)
            Text(name).note(12)
        }
        .padding(EdgeInsets(top: 8, leading: 12, bottom: 10, trailing: 10))
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card(12)
        .accessibilityElement(children: .combine)
    }

    private var choices: some View {
        VStack(alignment: .leading, spacing: 8) {
            row(T("Write for"), Shared.app.styles, chosen: dictation.style) { dictation.use(style: $0) }
            row(T("Tone"), Shared.app.tones, chosen: dictation.tone) { dictation.use(tone: $0) }
            HStack(spacing: 12) {
                Text(T("Translate into")).fontWeight(.semibold)
                Spacer(minLength: 0)
                Dropdown.languages(dictation, height: 32)
            }
            .padding(.trailing, 4)
        }
        .padding(EdgeInsets(top: 10, leading: 12, bottom: 10, trailing: 8))
        .card()
    }

    /// A heading, what the chosen one does, and a chip for each.
    @ViewBuilder private func row(_ heading: String, _ all: [Shared.App.Style], chosen: String, use: @escaping (String) -> Void) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 12) {
            Text(heading).fontWeight(.semibold)
            Spacer(minLength: 0)
            Text(T(all.first { $0.name == chosen }!.note)).note()
        }
        .padding(.trailing, 4)
        Flow(gap: 4, lineGap: 5) { ForEach(all, id: \.name) { chip($0.name, current: $0.name == chosen, use: use) } }
    }

    private func chip(_ name: String, current: Bool, use: @escaping (String) -> Void) -> some View {
        Button { use(name) } label: {
            Text(T(name)).font(.system(size: 13)).padding(.horizontal, 8).frame(height: 28)
        }
        .buttonStyle(current ? Filled(fill: .shared("Accent"), over: .shared("Accent"), ink: .black) : Filled())
        .pointerStyle(.link)
        .accessibilityAddTraits(current ? .isSelected : [])
    }
}
