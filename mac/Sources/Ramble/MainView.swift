import RambleCore
import SwiftUI

enum Page: String, CaseIterable {
    case home = "Home", history = "History", dictionary = "Dictionary", limits = "Limits", settings = "Settings"

    var symbol: String {
        switch self {
        case .home: "house"
        case .history: "clock.arrow.circlepath"
        case .dictionary: "book"
        case .limits: "stopwatch"
        case .settings: "gearshape"
        }
    }
}

/// Where the window is: a page, or a step of setting up.
@MainActor @Observable final class Place {
    var page = Page.home { didSet { shortcuts = false } }
    /// The shortcuts, on a screen of their own inside Settings.
    var shortcuts = false
    /// How it works, the key, then trying it. Nil once set up.
    private(set) var step: Int?
    /// Setup is only open to change the key.
    private(set) var changingKey = false
    /// Something has been dictated on the last step.
    var tested = false
    /// What is typed on Home, kept while you look at other pages.
    var trial = ""

    func setUp(_ step: Int?, changingKey: Bool = false) {
        self.step = step
        self.changingKey = changingKey
        if step == 0 { tested = false }
    }
}

/// Everything in the window: setting up, or the sidebar and a page.
struct MainView: View {
    let dictation: Dictation, place: Place

    var body: some View {
        Group {
            if let step = place.step {
                SetupView(dictation: dictation, place: place, step: step)
            } else {
                HStack(spacing: 0) {
                    Sidebar(dictation: dictation, place: place)
                    page.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(EdgeInsets(top: 20, leading: 32, bottom: 24, trailing: 28))
                }
            }
        }
        .font(.system(size: 14))
        .foregroundStyle(.white)
        .background(Color.shared("Back"))
        .environment(\.colorScheme, .dark)
        .environment(\.locale, L.locale)
        .id(dictation.appLanguage) // redraws every word when it changes
        .onChange(of: place.page) { dictation.stopChanging(); dictation.reload() }
        .onChange(of: place.shortcuts) { dictation.stopChanging() }
        // The allowance comes back while you watch.
        .task { while (try? await Task.sleep(for: .seconds(60))) != nil { dictation.reloadFigures() } }
        .onChange(of: place.step) { dictation.stopChanging(); dictation.keyNote = nil }
        .onChange(of: dictation.shortcutNotes) { _, notes in notes.values.forEach { AccessibilityNotification.Announcement($0).post() } }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in dictation.refresh() }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.didResignKeyNotification)) { _ in dictation.stopChanging() }
    }

    @ViewBuilder private var page: some View {
        switch place.page {
        case .home: HomePage(dictation: dictation, place: place)
        case .history: HistoryPage(dictation: dictation)
        case .dictionary: DictionaryPage(dictation: dictation)
        case .limits: LimitsPage(figures: dictation.figures)
        case .settings:
            if place.shortcuts { ShortcutsPage(dictation: dictation, place: place) } else { SettingsPage(dictation: dictation, place: place) }
        }
    }
}

private struct Sidebar: View {
    let dictation: Dictation, place: Place
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 11) {
                picture("MenuIcon").renderingMode(.template).resizable().frame(width: 34, height: 34)
                    .background(.black).clipShape(.rect(cornerRadius: 34 * 0.22))
                picture("Word").resizable().frame(width: 72, height: 15)
            }
            .accessibilityElement().accessibilityLabel("Ramble")
            .padding(.leading, 6).padding(.bottom, 16)

            ForEach(Page.allCases, id: \.self, content: tab)
            Spacer(minLength: 12)
            if let version = dictation.newVersion { update(version) }
            usage
        }
        .padding(EdgeInsets(top: 16, leading: 12, bottom: 12, trailing: 12))
        .frame(width: 216)
        .card()
        .padding(EdgeInsets(top: 8, leading: 12, bottom: 12, trailing: 0))
    }

    private func picture(_ name: String) -> Image {
        Image(nsImage: Bundle.main.url(forResource: name, withExtension: "svg").flatMap(NSImage.init(contentsOf:)) ?? NSImage())
    }

    private func tab(_ page: Page) -> some View { Tab(page: page, current: place.page == page) { place.page = page } }

    private struct Tab: View {
        let page: Page, current: Bool, action: () -> Void
        @State private var hovering = false

        var body: some View {
            Button(action: action) {
                HStack(spacing: 12) {
                    Image(systemName: page.symbol).font(.system(size: 15)).frame(width: 18)
                    Text(T(page.rawValue))
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 12).frame(height: 37)
            }
            .buttonStyle(Filled(fill: current ? .shared("Hover") : nil, over: current ? .shared("Hover") : nil, ink: current || hovering ? .white : .shared("Quiet")))
            .onHover { hovering = $0 }
            .accessibilityAddTraits(current ? .isSelected : [])
        }
    }

    private func update(_ version: String) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(T("Ramble {0} is ready", version)).fontWeight(.semibold).fixedSize(horizontal: false, vertical: true)
            Button { openURL(Updates.page) } label: {
                Text(T("Update")).font(.system(size: 14, weight: .semibold)).frame(maxWidth: .infinity).frame(height: 36)
            }
            .buttonStyle(.primary)
        }
        .padding(EdgeInsets(top: 12, leading: 14, bottom: 14, trailing: 14))
        .background(Color.shared("Raised"), in: .rect(cornerRadius: 12))
        .padding(.bottom, 4)
    }

    private var usage: some View {
        let figures = dictation.figures
        let percent = T("{0}%", Int((figures.used * 100).rounded(.up)))
        let left = figures.recordingsLeft == 0 ? T("No recordings left for now") : T("{0} of talking left", Usage.minutes(figures.minutesLeft))
        return Button { place.page = .limits } label: {
            VStack(alignment: .leading, spacing: 0) {
                HStack { Text(T("Used today")); Spacer(); Text(percent) }.fontWeight(.semibold)
                Progress(name: T("Free use"), value: figures.used).padding(.top, 10).padding(.bottom, 8)
                Text(left).note(12).multilineTextAlignment(.leading)
            }
            .padding(EdgeInsets(top: 12, leading: 14, bottom: 14, trailing: 14))
        }
        .buttonStyle(Filled(radius: 12))
        .pointerStyle(.link)
        .accessibilityLabel(T("Used today. Open Limits"))
        .accessibilityValue("\(percent), \(left)")
    }
}
