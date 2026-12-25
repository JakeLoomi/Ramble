import RambleCore
import SwiftUI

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
        panel.hasShadow = false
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
            .frame(minWidth: 129).frame(height: 36) // as wide as while listening, or wider
            .background { if state.showing == .thinking { Easing() } }
            .background(Color.shared("Back"))
            .clipShape(.capsule)
            .padding(1)
            .background(Color.shared("BarLine"), in: .capsule) // a thin edge, so it shows on dark windows
    }

    private func label(_ choice: BarState.Choice) -> some View {
        Button {
            state.open.toggle()
            state.more = false
            resize()
        } label: {
            HStack(spacing: 7) {
                Text(T(choice.value))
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
                        state.open = false
                        chosen(value)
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
