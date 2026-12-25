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

    /// Clicking it must never take focus from the box you are typing in.
    private final class Panel: NSPanel {
        override var canBecomeKey: Bool { false }
        override var canBecomeMain: Bool { false }
    }
    private final class Host: NSHostingView<BarView> {
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    }

    init(cancel: @escaping () -> Void, finish: @escaping () -> Void) {
        panel = Panel(contentRect: NSRect(x: 0, y: 0, width: 640, height: 60), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: true)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = false // the pill draws its own
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.contentView = Host(rootView: BarView(state: state, cancel: cancel, finish: finish))
    }

    func listening() {
        state.loudness = 0
        state.notice = nil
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
            panel.setFrameOrigin(NSPoint(x: screen.visibleFrame.midX - panel.frame.width / 2, y: screen.visibleFrame.minY + 12))
        }
        panel.orderFrontRegardless()
    }
}

struct BarView: View {
    let state: BarState, cancel: () -> Void, finish: () -> Void

    var body: some View {
        content
            .frame(height: 36)
            .background(Color.shared("Back"), in: .capsule)
            .padding(1)
            .background(Color.shared("BarLine"), in: .capsule) // a thin edge, so it shows on dark windows
            .shadow(color: .black.opacity(0.25), radius: 6, y: 2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .font(.system(size: 13))
            .foregroundStyle(.white)
    }

    @ViewBuilder private var content: some View {
        switch state.showing {
        case .listening:
            HStack(spacing: 11) {
                round("xmark", "Cancel", back: .shared("BarLine"), ink: .white, action: cancel)
                Group {
                    if let notice = state.notice {
                        Text(notice).foregroundStyle(Color.shared("Accent")).monospacedDigit()
                    } else {
                        Wave(loudness: state.loudness)
                    }
                }
                .frame(width: 45)
                round("checkmark", "Finish", back: .shared("Accent"), ink: .black, action: finish)
            }
            .padding(.horizontal, 5)
        case .thinking:
            HStack(spacing: 8) {
                ProgressView().controlSize(.small).environment(\.colorScheme, .dark)
                Text("Thinking")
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
        .accessibilityLabel("Listening")
    }

    private func height(_ i: Int) -> Double {
        let shape = 0.3 + 0.7 * sin(.pi * (Double(i) + 0.5) / Double(count))
        return 2.5 + 16 * loudness * shape * .random(in: 0.7...1)
    }
}
