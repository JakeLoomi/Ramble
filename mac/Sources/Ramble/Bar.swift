import RambleCore
import SwiftUI

@MainActor @Observable final class BarState {
    /// A label above the pill, for the style, tone or language, and the list it opens.
    struct Choice: Equatable, Identifiable {
        enum Kind { case style, tone, language }
        var id: Kind, heading: String, value: String, few: [String]
        /// What "More languages" shows, if anything.
        var all: [String]?
    }

    var choices: [Choice] = []
    /// The shortcuts and what they do, in a line under the pill.
    struct Hint { let keys: Shortcut, does: String }
    var hints: [Hint] = []
    /// Whose list is showing.
    var open: Choice.Kind?
    var more = false
    enum Showing: Equatable { case listening, thinking, message(String) }
    var showing = Showing.listening
    var hintShows: Bool { showing == .listening && !hints.isEmpty }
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

    init(cancel: @escaping () -> Void, finish: @escaping () -> Void, chosen: @escaping (BarState.Choice.Kind, String) -> Void) {
        panel = Panel(contentRect: NSRect(x: 0, y: 0, width: 640, height: 60), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        let host = Host(rootView: BarView(state: state, cancel: cancel, finish: finish, chosen: chosen) { [weak self] in self?.fit() })
        host.sizingOptions = [] // fit() decides
        panel.contentView = host
    }

    /// No choices hides the labels, and the list if one was open.
    func offer(_ choices: [BarState.Choice], hints: [BarState.Hint]) {
        state.choices = choices
        if choices.isEmpty { state.open = nil }
        state.hints = hints
        fit()
    }

    /// Only about as big as what there is to click. letClicksThrough() sees to the gaps.
    private func fit() {
        var size = NSSize(width: 640, height: 60)
        if state.showing == .listening {
            size.width = state.choices.count > 1 || state.hintShows ? 310 : 250
            if !state.choices.isEmpty { size.height = state.open != nil ? 390 : 92 }
        }
        // The hint goes under the pill, so the window grows downwards for it and the pill stays put.
        let below: CGFloat = state.hintShows ? BarView.hintRoom : 0
        size.height += below
        panel.setFrame(NSRect(x: foot.x - size.width / 2, y: foot.y - below, width: size.width, height: size.height), display: true)
    }

    func listening() {
        state.loudness = 0
        state.notice = nil
        state.choices = []
        state.hints = []
        state.open = nil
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
        letClicksThrough()
    }

    /// The clear parts of the window would take clicks meant for the app behind, so it only takes them near something to click.
    private func letClicksThrough() {
        guard state.showing == .listening else { return }
        let mouse = NSEvent.mouseLocation, x = mouse.x - foot.x, up = mouse.y - foot.y
        // Going up from the foot: 8 of padding, the pill to 46, the labels to 78, then a list from 82.
        let near: Bool
        if up < 48 {
            near = up >= 6 && abs(x) <= 68
        } else if up < 80 {
            near = !state.choices.isEmpty
        } else if let choice = state.choices.first(where: { $0.id == state.open }) {
            let middle: CGFloat = state.choices.count == 1 ? 0 : choice.id == .style ? -50 : 50
            near = abs(x - middle) <= 105
        } else {
            near = false
        }
        panel.ignoresMouseEvents = !near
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
            foot = NSPoint(x: screen.visibleFrame.midX, y: screen.visibleFrame.minY + 16) // and 8 of padding
        }
        fit()
        guard !panel.isVisible else { return }
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { $0.duration = 0.12; panel.animator().alphaValue = 1 }
    }
}

struct BarView: View {
    let state: BarState, cancel: () -> Void, finish: () -> Void
    let chosen: (BarState.Choice.Kind, String) -> Void, resize: () -> Void
    /// The pill is 24 above the edge of the screen: 8 of padding and 16 below the window. The hint takes 22 of that.
    static let hintRoom: CGFloat = 14

    var body: some View {
        VStack(spacing: 4) {
            Spacer(minLength: 0)
            if state.showing == .listening, !state.choices.isEmpty {
                if let choice = state.choices.first(where: { $0.id == state.open }) {
                    // ponytail: roughly above its own label, as their widths vary. Measure them if it ever looks off.
                    list(choice).offset(x: state.choices.count == 1 ? 0 : choice.id == .style ? -50 : 50)
                }
                HStack(spacing: 4) { ForEach(state.choices) { label($0) } }
            }
            pill
            if state.hintShows { hintLine }
        }
        .padding(.bottom, state.hintShows ? 2 : 8) // 4 of spacing, 16 of hint and 2 make the 8 and hintRoom
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .font(.system(size: 13))
        .foregroundStyle(.white)
    }

    /// No box, so the words need a few shadows to read on white too.
    private var hintLine: some View {
        HStack(spacing: 12) {
            ForEach(Array(state.hints.enumerated()), id: \.offset) { _, hint in
                HStack(spacing: 5) {
                    Keycaps(shortcut: hint.keys, small: true)
                    Text(hint.does).font(.system(size: 11, weight: .semibold)).lineLimit(1).fixedSize()
                        .shadow(color: .black, radius: 1).shadow(color: .black, radius: 1.5).shadow(color: .black, radius: 2)
                }
            }
        }
        .frame(height: 16)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(state.hints.map { "\($0.keys.spokenName) \($0.does)" }.joined(separator: ", "))
    }

    private var pill: some View {
        content
            .frame(minWidth: 129).frame(height: 36) // as wide as while listening, or wider
            .background { if state.showing == .thinking { Easing() } }
            .background(Color.shared("Back"))
            .clipShape(.capsule)
            .padding(1)
            .background(Color.shared("BarLine"), in: .capsule) // a thin edge, so it shows on dark windows
    }

    private func label(_ choice: BarState.Choice) -> some View {
        Button {
            state.open = state.open == choice.id ? nil : choice.id
            state.more = false
            resize()
        } label: {
            HStack(spacing: 7) {
                Text(T(choice.value)).lineLimit(1).fixedSize()
                Image(systemName: "chevron.up").font(.system(size: 9)).foregroundStyle(Color.shared("BarQuiet"))
            }
            .font(.system(size: 12, weight: .semibold))
            .padding(.horizontal, 14)
            .frame(height: 26)
            .background(Color.shared("Back"), in: .rect(cornerRadius: 11))
            .padding(1)
            .background(Color.shared("BarLine"), in: .rect(cornerRadius: 12))
            .contentShape(.rect(cornerRadius: 12))
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .accessibilityLabel("\(choice.heading): \(T(choice.value))")
    }

    private func list(_ choice: BarState.Choice) -> some View {
        let shown = state.more ? choice.all ?? choice.few : choice.few
        let extra = choice.all != nil && !state.more
        return ScrollView {
            VStack(spacing: 0) {
                ForEach(shown, id: \.self) { value in
                    let current = value == choice.value
                    item(T(value), fill: current ? .shared("Hover") : nil, ink: current ? .shared("Accent") : .white) {
                        state.open = nil
                        chosen(choice.id, value)
                        resize()
                    }
                }
                if extra {
                    item(T("More languages"), ink: .shared("Quiet")) { state.more = true }
                }
            }
            .padding(4)
        }
        .frame(minWidth: 168)
        .fixedSize(horizontal: true, vertical: false)
        .frame(height: min(298, Double(shown.count + (extra ? 1 : 0)) * 28 + 8))
        .background(Color.shared("Back"), in: .rect(cornerRadius: 11))
        .padding(1)
        .background(Color.shared("BarLine"), in: .rect(cornerRadius: 12))
    }

    private func item(_ text: String, fill: Color? = nil, ink: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(text).fontWeight(.semibold).padding(.horizontal, 14).frame(maxWidth: .infinity).frame(height: 28)
        }
        .buttonStyle(Filled(fill: fill, ink: ink))
        .pointerStyle(.link)
    }

    @ViewBuilder private var content: some View {
        switch state.showing {
        case .listening:
            HStack(spacing: 11) {
                Round(name: T("Cancel"), lines: [[CGPoint(x: 0, y: 0), CGPoint(x: 8, y: 8)], [CGPoint(x: 8, y: 0), CGPoint(x: 0, y: 8)]],
                      size: CGSize(width: 8, height: 8), back: .shared("BarLine"), ink: .white, action: cancel)
                Group {
                    if let notice = state.notice {
                        Text(notice).foregroundStyle(Color.shared("Accent")).monospacedDigit()
                    } else {
                        Wave(loudness: state.loudness)
                    }
                }
                .frame(width: 45)
                Round(name: T("Finish"), lines: [[CGPoint(x: 0, y: 4), CGPoint(x: 3.5, y: 7.5), CGPoint(x: 10, y: 0)]],
                      size: CGSize(width: 10, height: 7.5), back: .shared("Accent"), ink: .black, action: finish)
            }
            .padding(.horizontal, 5)
        case .thinking:
            Text(T("Thinking")).foregroundStyle(Color.shared("Quiet")).padding(.horizontal, 20)
        case .message(let text):
            Text(text).lineLimit(1).truncationMode(.tail).padding(.horizontal, 20)
        }
    }
}

/// The cross and the tick, drawn as on Windows.
private struct Round: View {
    let name: String, lines: [[CGPoint]], size: CGSize, back: Color, ink: Color, action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button { action() } label: {
            Path { path in
                for line in lines { path.addLines(line) }
            }
            .stroke(ink, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
            .frame(width: size.width, height: size.height)
            .frame(width: 26, height: 26).background(back, in: .circle).contentShape(.circle)
        }
        .buttonStyle(.plain)
        .opacity(hovering ? 0.8 : 1)
        .onHover { hovering = $0 }
        .pointerStyle(.link)
        .accessibilityLabel(name)
    }
}

/// Groq gives no progress, so this eases towards the end and waits there.
private struct Easing: View {
    @State private var progress = 0.0

    var body: some View {
        Color.shared("BarLine").scaleEffect(x: progress, anchor: .leading)
            .onAppear { withAnimation(.timingCurve(0.5, 1, 0.89, 1, duration: 2.5)) { progress = 0.92 } }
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
