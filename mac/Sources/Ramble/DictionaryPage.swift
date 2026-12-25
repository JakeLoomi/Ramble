import RambleCore
import SwiftUI

struct DictionaryPage: View {
    let dictation: Dictation
    @State private var word = ""
    @FocusState private var typing: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(T("Dictionary")).title()
            Text(T("Add names and terms so Ramble spells them your way")).note(14).padding(.top, 8).padding(.bottom, 20)
            HStack(spacing: 8) {
                TextField(T("New word"), text: $word, prompt: Text(T("A name or phrase")).foregroundStyle(Color.shared("Quiet")))
                    .textFieldStyle(.plain).tint(.white).focused($typing).onSubmit(add)
                    .onChange(of: word) { if word.count > 60 { word = String(word.prefix(60)) } }
                    .padding(.horizontal, 15).frame(height: 42).field(focused: typing)
                TextButton(text: T("Add word"), style: .primary, height: 42, action: add)
            }
            .padding(.bottom, 16)
            if dictation.words.isEmpty {
                Text(T("Your words will appear here")).foregroundStyle(Color.shared("Quiet")).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    Flow { ForEach(dictation.words, id: \.self, content: tag) }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    private func add() {
        // Kept in the box if it couldn't be saved.
        if word.contains(where: { !$0.isWhitespace }) && dictation.add(word: word) { word = "" }
        typing = true
    }

    private func tag(_ word: String) -> some View {
        HStack(spacing: 8) {
            Text(word)
            Button { dictation.remove(word: word) } label: {
                Image(systemName: "xmark").font(.system(size: 10, weight: .medium)).frame(width: 28, height: 28)
            }
            .buttonStyle(.bare)
            .help(T("Remove"))
            .accessibilityLabel(T("Remove {0}", word))
        }
        .padding(EdgeInsets(top: 4, leading: 14, bottom: 4, trailing: 4))
        .card(10)
    }
}
