import RambleCore
import SwiftUI

struct HistoryPage: View {
    let dictation: Dictation
    @State private var clearing = false
    @State private var copied: UUID?

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(T("History")).title()
                    Text(T("Your last 500 dictations, encrypted and saved only on this Mac")).note(14)
                }
                Spacer(minLength: 0)
                if !dictation.history.isEmpty {
                    TextButton(text: T("Clear")) { clearing = true }.accessibilityLabel(T("Clear history"))
                }
            }
            if dictation.history.isEmpty {
                Text(dictation.historyProblem ?? T("Your dictations will appear here")).foregroundStyle(Color.shared("Quiet"))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 8) {
                        ForEach(History.days(dictation.history), id: \.entries.first?.id) { day in
                            Text(day.day).font(.system(size: 13, weight: .semibold)).foregroundStyle(Color.shared("Quiet"))
                                .padding(.top, 12).accessibilityAddTraits(.isHeader)
                            ForEach(day.entries, content: row)
                        }
                    }
                }
            }
        }
        .alert(T("Clear history"), isPresented: $clearing) {
            Button(T("Clear"), role: .destructive) { dictation.clearHistory() }
            Button(T("Cancel"), role: .cancel) {}
        } message: {
            Text(T("Delete every past dictation from this Mac? This can't be undone."))
        }
    }

    private func row(_ entry: History.Entry) -> some View {
        HStack(alignment: .top, spacing: 0) {
            Text(entry.date.formatted(.dateTime.hour().minute().locale(L.locale)))
                .font(.system(size: 13)).foregroundStyle(Color.shared("Quiet")).frame(width: 72, alignment: .leading).padding(.top, 5)
            Text(entry.text).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading).padding(.top, 4)
            TextButton(text: copied == entry.id ? T("Copied") : T("Copy"), height: 30, padding: 10, size: 13, minWidth: 64) {
                dictation.copy(entry.text)
                copied = entry.id
                Task {
                    try? await Task.sleep(for: .seconds(1.5))
                    if copied == entry.id { copied = nil }
                }
            }
            .padding(.leading, 12)
        }
        .padding(.horizontal, 16).padding(.vertical, 12)
        .card(12)
    }
}
