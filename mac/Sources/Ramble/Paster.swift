import AppKit
import Carbon.HIToolbox
import RambleCore

/// Copies text, then presses Command-V in the app in front if macOS allows it.
@MainActor enum Paster {
    /// macOS 27.3 and later can say whether one app may be controlled. Looked up by name, as older versions of Xcode and macOS don't have it.
    private static let targetOption: CFString? = {
        guard let found = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "kAXTrustedCheckOptionTargetBundleIdentifier") else { return nil }
        return found.assumingMemoryBound(to: Unmanaged<CFString>.self).pointee.takeUnretainedValue()
    }()
    static var asksPerApp: Bool { targetOption != nil }

    static func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }

    /// True if Command-V was sent. That is no promise it arrived: macOS drops a refused one without an error.
    static func insert(_ text: String) async -> Bool {
        copy(text)
        for _ in 0..<100 where modifiersHeld { try? await Task.sleep(for: .milliseconds(20)) }

        // Asked every time, as it can change at any moment. Never shows a prompt.
        let front = NSWorkspace.shared.frontmostApplication
        let route = PasteRoute.choose(
            appInFront: front != nil, isRamble: front == .current, allowed: allowed(front?.bundleIdentifier),
            perAppCheck: asksPerApp, passwordField: IsSecureEventInputEnabled(), modifiersHeld: modifiersHeld)
        switch route {
        case .copyOnly: return false
        case .ourselves: return NSApp.sendAction(#selector(NSText.paste(_:)), to: nil, from: nil)
        case .straightToApp, .everywhere:
            for down in [true, false] {
                guard let key = CGEvent(keyboardEventSource: nil, virtualKey: Keys.paste, keyDown: down) else { return false }
                key.flags = .maskCommand
                if route == .straightToApp { key.postToPid(front!.processIdentifier) } else { key.post(tap: .cghidEventTap) }
            }
            return true
        }
    }

    private static var modifiersHeld: Bool { !NSEvent.modifierFlags.isDisjoint(with: [.command, .control, .option, .shift]) }

    private static func allowed(_ app: String?) -> Bool {
        guard let targetOption else { return AXIsProcessTrusted() }
        guard let app else { return false }
        return AXIsProcessTrustedWithOptions([targetOption: app] as CFDictionary)
    }

    /// Only from a button, never while dictating. Opens Settings too, as the prompt often doesn't appear.
    static func askPermission() {
        _ = AXIsProcessTrustedWithOptions(["AXTrustedCheckOptionPrompt": true] as CFDictionary)
        openSettings("Privacy_Accessibility")
    }

    static func openSettings(_ pane: String) {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)")!)
    }
}
