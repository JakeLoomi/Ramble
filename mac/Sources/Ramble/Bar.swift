import RambleCore
import SwiftUI

extension Color {
    /// By its name in shared/app.json.
    static func shared(_ name: String) -> Color {
        let number = Int(Shared.app.colours[name]!.dropFirst(), radix: 16)!
        return Color(red: Double(number >> 16) / 255, green: Double(number >> 8 & 255) / 255, blue: Double(number & 255) / 255)
    }
}

@MainActor @Observable final class BarState {
    /// The style or language label above the pill, and the list it opens.
    struct Choice: Equatable {
        var heading: String, value: String, few: [String]
        /// What "More languages" shows, if anything.
        var all: [String]?
    }

    var choice: Choice?
    var open = false
    var more = false
    enum Showing: Equatable { case listening, thinking, message(String) }
    var showing = Showing.listening
    var loudness = 0.0
    var notice: String?
}

/// The dark pill at the bottom of the screen: cancel, live bars, finish. Then "Thinking" while Groq works.
@MainActor final class Bar {
    let state = BarState()
    private let panel: NSPanel
    private var turn = 0
    /// The middle of the bottom edge, as the window grows upwards from there.
    private var foot = NSPoint.zero

    /// Clicking it must never take focus from the box you are typing in.
    private final class Panel: NSPanel {
        override var canBecomeKey: Bool { false }
        override var canBecomeMain: Bool { false }
    }
    private final class Host: NSHostingView<BarView> {
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    }

    init(cancel: @escaping () -> Void, finish: @escaping () -> Void, chosen: @escaping (String) -> Void) {
        panel = Panel(contentRect: NSRect(x: 0, y: 0, width: 640, height: 60), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false // the pill draws its own
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        let host = Host(rootView: BarView(state: state, cancel: cancel, finish: finish, chosen: chosen) { [weak self] in self?.fit() })
        host.sizingOptions = [] // fit() decides
        panel.contentView = host
    }

    func offer(_ choice: BarState.Choice) {
        state.choice = choice
        fit()
    }

    /// Only as big as what there is to click, so it never swallows clicks meant for the app behind.
    private func fit() {
        var size = NSSize(width: 640, height: 60)
        if state.showing == .listening {
            size.width = 250
            if state.choice != nil { size.height = state.open ? 390 : 92 }
        }
        panel.setFrame(NSRect(x: foot.x - size.width / 2, y: foot.y, width: size.width, height: size.height), display: true)
    }

    func listening() {
        state.loudness = 0
        state.notice = nil
        state.choice = nil
        state.open = false
        state.more = false
        show(.listening)
    }

    func thinking() { show(.thinking) }

    /// Shows a message for a few seconds.
    func flash(_ message: String) {
        show(.message(message))
        NSAccessibility.post(element: panel, notification: .announcementRequested, userInfo: [
            .announcement: message, .priority: NSAccessibilityPriorityLevel.high.rawValue,
        ])
        let mine = turn
        Task {
            try? await Task.sleep(for: .seconds(message.count > 40 ? 6 : 3)) // long ones are problems, worth reading
            if mine == turn { hide() }
        }
    }

    /// 0 to 1, the loudest recent sample.
    func push(_ level: Double) {
        let target = level < 0.005 ? 0 : min(1, (level / 0.27).squareRoot())
        state.loudness += (target - state.loudness) * (target > state.loudness ? 0.7 : 0.35)
    }

    func hide() {
        turn += 1
        panel.orderOut(nil)
    }

    private func show(_ showing: BarState.Showing) {
        turn += 1
        state.showing = showing
        // Only click-through when there is nothing to click.
        panel.ignoresMouseEvents = showing != .listening
        if !panel.isVisible, let screen = NSScreen.screens.first(where: { $0.frame.contains(NSEvent.mouseLocation) }) ?? .main {
            foot = NSPoint(x: screen.visibleFrame.midX, y: screen.visibleFrame.minY + 12)
        }
        fit()
        panel.orderFrontRegardless()
    }
}

struct BarView: View {
    let state: BarState, cancel: () -> Void, finish: () -> Void
    let chosen: (String) -> Void, resize: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 0)
            if state.showing == .listening, let choice = state.choice {
                if state.open { list(choice) }
                label(choice)
            }
            pill
        }
        .padding(.bottom, 8)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .font(.system(size: 13))
        .foregroundStyle(.white)
    }

    private var pill: some View {
        content
            .frame(height: 36)
            .background(Color.shared("Back"), in: .capsule)
            .padding(1)
            .background(Color.shared("BarLine"), in: .capsule) // a thin edge, so it shows on dark windows
            .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
    }

    private func label(_ choice: BarState.Choice) -> some View {
        Button {
            state.open.toggle()
            state.more = false
            resize()
        } label: {
            HStack(spacing: 7) {
                Text(T(choice.value))
                Image(systemName: "chevron.up").font(.system(size: 8, weight: .bold)).foregroundStyle(Color.shared("BarQuiet"))
            }
            .font(.system(size: 12))
            .padding(.horizontal, 12)
            .frame(height: 24)
            .background(Color.shared("Back"), in: .capsule)
            .padding(1)
            .background(Color.shared("BarLine"), in: .capsule)
            .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(choice.heading): \(T(choice.value))")
    }

    private func list(_ choice: BarState.Choice) -> some View {
        let shown = state.more ? choice.all ?? choice.few : choice.few
        let extra = choice.all != nil && !state.more
        return ScrollView {
            VStack(spacing: 0) {
                ForEach(shown, id: \.self) { value in
                    item(T(value), current: value == choice.value) {
                        state.open = false
                        chosen(value)
                        resize()
                    }
                }
                if extra {
                    item(T("More languages"), current: false, ink: .shared("Quiet")) { state.more = true }
                }
            }
            .padding(4)
        }
        .frame(width: 180, height: min(290, Double(shown.count + (extra ? 1 : 0)) * 28 + 8))
        .background(Color.shared("Back"), in: .rect(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.shared("BarLine")))
    }

    private func item(_ text: String, current: Bool, ink: Color = .white, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).foregroundStyle(current ? Color.shared("Accent") : ink)
                .frame(maxWidth: .infinity).frame(height: 28)
                .background(current ? Color.shared("Hover") : .clear, in: .rect(cornerRadius: 8))
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder private var content: some View {
        switch state.showing {
        case .listening:
            HStack(spacing: 11) {
                round("xmark", T("Cancel"), back: .shared("BarLine"), ink: .white, action: cancel)
                Group {
                    if let notice = state.notice {
                        Text(notice).foregroundStyle(Color.shared("Accent")).monospacedDigit()
                    } else {
                        Wave(loudness: state.loudness)
                    }
                }
                .frame(width: 45)
                round("checkmark", T("Finish"), back: .shared("Accent"), ink: .black, action: finish)
            }
            .padding(.horizontal, 5)
        case .thinking:
            HStack(spacing: 8) {
                ProgressView().controlSize(.small).environment(\.colorScheme, .dark)
                Text(T("Thinking"))
            }
            .padding(.horizontal, 18)
        case .message(let text):
            Text(text).lineLimit(1).truncationMode(.tail).padding(.horizontal, 20)
        }
    }

    private func round(_ symbol: String, _ name: String, back: Color, ink: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 11, weight: .bold)).foregroundStyle(ink)
                .frame(width: 26, height: 26).background(back, in: .circle).contentShape(.circle)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
    }
}

/// Tallest in the middle, with a little variety so it looks like speech.
private struct Wave: View {
    let loudness: Double
    private let count = 10

    var body: some View {
        HStack(spacing: 2) {
            ForEach(0..<count, id: \.self) { i in
                Capsule().frame(width: 2.5, height: height(i))
            }
        }
        .animation(.linear(duration: 0.07), value: loudness)
        .accessibilityLabel(T("Listening"))
    }

    private func height(_ i: Int) -> Double {
        let shape = 0.3 + 0.7 * sin(.pi * (Double(i) + 0.5) / Double(count))
        return 2.5 + 16 * loudness * shape * .random(in: 0.7...1)
    }
}
