import RambleCore
import SwiftUI

// The look both apps share. Sizes come from Ramble.xaml, colours from shared/app.json.

extension Color {
    /// By its name in shared/app.json.
    static func shared(_ name: String) -> Color {
        let number = Int(Shared.app.colours[name]!.dropFirst(), radix: 16)!
        return Color(red: Double(number >> 16) / 255, green: Double(number >> 8 & 255) / 255, blue: Double(number & 255) / 255)
    }
}

extension View {
    /// Small grey text that explains something.
    func note(_ size: Double = 13) -> some View {
        font(.system(size: size)).foregroundStyle(Color.shared("Quiet")).fixedSize(horizontal: false, vertical: true)
    }

    func title() -> some View { font(.system(size: 32, weight: .bold)).fixedSize(horizontal: false, vertical: true).accessibilityAddTraits(.isHeader) }

    /// A big number, which shrinks rather than being cut off.
    func stat(_ size: Double) -> some View { font(.system(size: size, weight: .bold)).lineLimit(1).minimumScaleFactor(0.4).frame(height: size * 1.2) }

    func card(_ radius: Double = 16) -> some View { background(Color.shared("Card"), in: .rect(cornerRadius: radius)) }

    /// The box around somewhere to type.
    func field(focused: Bool, fill: String = "Card") -> some View {
        background(Color.shared(fill), in: .rect(cornerRadius: 10))
            .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.shared(focused ? "Accent" : "Line")))
    }
}

/// Every button: a rounded fill that lightens under the pointer, and a yellow ring when picked with the keyboard.
struct Filled: ButtonStyle {
    var fill: Color? = .shared("Raised"), over: Color? = .shared("Hover")
    var ink = Color.white, radius = 10.0

    func makeBody(configuration: Configuration) -> some View { Fill(style: self, label: configuration.label) }

    private struct Fill: View {
        let style: Filled, label: Configuration.Label
        @State private var hovering = false
        @Environment(\.isEnabled) private var enabled
        @Environment(\.isFocused) private var focused

        var body: some View {
            label
                .foregroundStyle(style.ink)
                .background((hovering && enabled ? style.over : style.fill) ?? .clear, in: .rect(cornerRadius: style.radius))
                .overlay { if focused { RoundedRectangle(cornerRadius: style.radius + 3).strokeBorder(Color.shared("Accent"), lineWidth: 2).padding(-3) } }
                .contentShape(.rect(cornerRadius: style.radius))
                .opacity(enabled ? 1 : 0.5)
                .focusEffectDisabled()
                .onHover { hovering = $0 }
        }
    }
}

extension ButtonStyle where Self == Filled {
    /// The yellow one.
    static var primary: Filled { Filled(fill: .shared("Accent"), over: .shared("AccentHover"), ink: .black) }
    static var bare: Filled { Filled(fill: nil, over: nil) }
}

/// A button with a word or two in it.
struct TextButton: View {
    let text: String
    var style = Filled(), height = 36.0, padding = 14.0, size = 14.0, minWidth = 0.0
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(text).font(.system(size: size, weight: .semibold)).lineLimit(1).fixedSize()
                .padding(.horizontal, padding).frame(minWidth: minWidth).frame(height: height)
        }
        .buttonStyle(style)
    }
}

struct Keycaps: View {
    let shortcut: Shortcut
    /// For the line under the bar.
    var small = false

    var body: some View {
        HStack(spacing: small ? 3 : 4) {
            ForEach(Array(shortcut.caps.enumerated()), id: \.offset) { _, cap in
                Text(cap).font(.system(size: small ? 10 : 13, weight: .semibold)).foregroundStyle(.white)
                    .padding(.horizontal, small ? 5 : 8).frame(minWidth: small ? 18 : 26).frame(height: small ? 16 : 24)
                    .background(Color.shared("Keycap"), in: .rect(cornerRadius: small ? 4 : 6))
            }
        }
        .padding(.horizontal, small ? 0 : 10).frame(height: small ? 16 : 36)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(shortcut.spokenName)
    }
}

/// A shortcut's keys. Click it, then press new ones.
struct ShortcutButton: View {
    let dictation: Dictation, title: String, name: String, shortcut: Shortcut

    var body: some View {
        let changing = dictation.changing == name
        Button { if changing { dictation.stopChanging() } else { dictation.change(name) } } label: {
            if changing {
                Text(T("Press keys")).font(.system(size: 14, weight: .semibold)).padding(.horizontal, 10).frame(height: 36)
            } else {
                Keycaps(shortcut: shortcut)
            }
        }
        .buttonStyle(Filled())
        .accessibilityLabel(T("Change: " + title))
        .accessibilityValue(changing ? T("Press keys") : shortcut.spokenName)
    }
}

struct Switch: View {
    let name: String
    @Binding var on: Bool

    var body: some View {
        Button { on.toggle() } label: {
            Circle().fill(on ? Color.shared("Back") : .white).frame(width: 24, height: 24).padding(2)
                .frame(width: 46, alignment: on ? .trailing : .leading)
        }
        .buttonStyle(Filled(fill: .shared(on ? "Accent" : "Line"), over: .shared(on ? "Accent" : "Line"), radius: 14))
        .accessibilityRepresentation { Toggle(name, isOn: $on) }
    }
}

/// A dropdown. The list it opens is the Mac's own menu, so arrow keys and typing a name work.
struct Dropdown: View {
    let name: String, options: [(value: String, label: String)], chosen: String
    var width = 200.0, height = 36.0
    let choose: (String) -> Void

    var body: some View {
        let label = options.first { $0.value == chosen }?.label ?? chosen
        Menu {
            Picker(name, selection: Binding(get: { chosen }, set: { choose($0) })) {
                ForEach(options, id: \.value) { Text($0.label).tag($0.value) }
            }
            .pickerStyle(.inline).labelsHidden()
        } label: {
            HStack(spacing: 8) {
                Text(label).font(.system(size: 14, weight: .semibold)).lineLimit(1).minimumScaleFactor(0.7)
                Spacer(minLength: 0)
                Image(systemName: "chevron.down").font(.system(size: 10, weight: .medium)).foregroundStyle(Color.shared("Quiet"))
            }
            .padding(.horizontal, 14).frame(width: width, height: height)
        }
        .menuStyle(.button).menuIndicator(.hidden).buttonStyle(Filled())
        .fixedSize()
        .accessibilityLabel(name)
        .accessibilityValue(label)
    }

    /// Translate's language.
    static func languages(_ dictation: Dictation, height: Double = 36) -> Dropdown {
        Dropdown(name: T("Translate into"), options: dictation.sortedLanguages.map { ($0, T($0)) }, chosen: dictation.language, height: height) { dictation.use(language: $0) }
    }

    static func appLanguages(_ dictation: Dictation, width: Double = 200) -> Dropdown {
        Dropdown(name: T("App language"), options: Shared.app.appLanguages.map { ($0.code, $0.name) }, chosen: dictation.appLanguage, width: width) { dictation.use(appLanguage: $0) }
    }
}

struct Progress: View {
    let name: String, value: Double
    var height = 6.0

    var body: some View {
        GeometryReader { space in
            RoundedRectangle(cornerRadius: 3).fill(Color.shared("Hover"))
            RoundedRectangle(cornerRadius: 3).fill(Color.shared("Accent")).frame(width: space.size.width * min(1, max(0, value)))
        }
        .frame(height: height)
        .accessibilityElement()
        .accessibilityLabel(name)
        .accessibilityValue(value.formatted(.percent.precision(.fractionLength(0)).locale(L.locale)))
    }
}

/// Somewhere to try dictating.
struct TrialBox: View {
    @Binding var text: String
    let hint: String
    var fill = "Card", focusFirst = false
    @FocusState private var focused: Bool

    var body: some View {
        TextEditor(text: $text)
            .font(.system(size: 14)).foregroundStyle(.white).tint(.white)
            .scrollContentBackground(.hidden)
            .focused($focused)
            .padding(.leading, 10).padding(.trailing, 4).padding(.vertical, 11)
            .overlay(alignment: .topLeading) {
                if text.isEmpty {
                    Text(hint).font(.system(size: 14)).foregroundStyle(Color.shared("Quiet"))
                        .padding(.horizontal, 15).padding(.vertical, 11)
                        .allowsHitTesting(false).accessibilityHidden(true)
                }
            }
            .field(focused: focused, fill: fill)
            .accessibilityLabel(T("Try it here"))
            .accessibilityHint(hint)
            .onAppear { if focusFirst { focused = true } }
    }
}

/// Left to right, then on to the next line.
struct Flow: Layout {
    var gap = 8.0, lineGap = 8.0

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { place(subviews, proposal.width ?? .infinity).size }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for (view, frame) in zip(subviews, place(subviews, bounds.width).frames) {
            view.place(at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY), proposal: ProposedViewSize(frame.size))
        }
    }

    private func place(_ views: Subviews, _ width: Double) -> (frames: [CGRect], size: CGSize) {
        var frames: [CGRect] = [], x = 0.0, y = 0.0, line = 0.0, widest = 0.0
        for view in views {
            let ideal = view.sizeThatFits(.unspecified)
            let size = ideal.width > width ? view.sizeThatFits(ProposedViewSize(width: width, height: nil)) : ideal
            if x > 0 && x + size.width > width { x = 0; y += line + lineGap; line = 0 }
            frames.append(CGRect(origin: CGPoint(x: x, y: y), size: size))
            widest = max(widest, x + size.width)
            x += size.width + gap
            line = max(line, size.height)
        }
        return (frames, CGSize(width: widest, height: y + line))
    }
}
