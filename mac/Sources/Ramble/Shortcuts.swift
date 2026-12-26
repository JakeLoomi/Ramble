import AppKit
import Carbon.HIToolbox
import RambleCore

/// A key with modifiers. `key` is a place on the keyboard, so it is named using the current layout.
struct Shortcut: Codable, Equatable {
    var key: UInt32, modifiers: UInt32 // Carbon's numbers

    static let dictate = Shortcut(key: UInt32(kVK_ANSI_D), modifiers: UInt32(controlKey | optionKey))
    static let exact = Shortcut(key: UInt32(kVK_ANSI_W), modifiers: UInt32(controlKey | optionKey))
    static let translate = Shortcut(key: UInt32(kVK_ANSI_T), modifiers: UInt32(controlKey | optionKey))
    static let tab = Shortcut(key: UInt32(kVK_Tab), modifiers: 0)
    static let shiftTab = Shortcut(key: UInt32(kVK_Tab), modifiers: UInt32(shiftKey))
    static let open = Shortcut(key: UInt32(kVK_ANSI_R), modifiers: UInt32(controlKey | optionKey))
    static let escape = Shortcut(key: UInt32(kVK_Escape), modifiers: 0)

    init(key: UInt32, modifiers: UInt32) { self.key = key; self.modifiers = modifiers }

    init(_ event: NSEvent) {
        key = UInt32(event.keyCode)
        modifiers = [(NSEvent.ModifierFlags.control, controlKey), (.option, optionKey), (.shift, shiftKey), (.command, cmdKey)]
            .reduce(0) { event.modifierFlags.contains($1.0) ? $0 | UInt32($1.1) : $0 }
    }

    /// F1 to F20 can't be typed, so they are fine alone. Anything else needs Control or Command, or it would swallow ordinary typing.
    var isSafe: Bool { modifiers & UInt32(controlKey | cmdKey) != 0 || Keys.functionKeys[Int(key)] != nil }

    /// One for each keycap.
    var caps: [String] {
        [(controlKey, "⌃"), (optionKey, "⌥"), (shiftKey, "⇧"), (cmdKey, "⌘")]
            .filter { modifiers & UInt32($0.0) != 0 }.map(\.1) + [Keys.name(Int(key))]
    }

    var name: String { caps.joined() }

    var spokenName: String {
        ([(controlKey, "Control"), (optionKey, "Option"), (shiftKey, "Shift"), (cmdKey, "Command")]
            .filter { modifiers & UInt32($0.0) != 0 }.map(\.1) + [Keys.name(Int(key))]).joined(separator: " ")
    }
}

/// What the keys type in the current keyboard layout.
@MainActor enum Keys {
    nonisolated static let functionKeys: [Int: String] = Dictionary(uniqueKeysWithValues: [
        kVK_F1, kVK_F2, kVK_F3, kVK_F4, kVK_F5, kVK_F6, kVK_F7, kVK_F8, kVK_F9, kVK_F10,
        kVK_F11, kVK_F12, kVK_F13, kVK_F14, kVK_F15, kVK_F16, kVK_F17, kVK_F18, kVK_F19, kVK_F20,
    ].enumerated().map { ($1, "F\($0 + 1)") })
    nonisolated static let named = [
        kVK_Space: "Space", kVK_Return: "↩", kVK_Tab: "⇥", kVK_Delete: "⌫", kVK_ForwardDelete: "⌦", kVK_Escape: "Esc",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓",
        kVK_Home: "↖", kVK_End: "↘", kVK_PageUp: "⇞", kVK_PageDown: "⇟",
    ]

    nonisolated static func name(_ key: Int) -> String {
        named[key].map { T($0) } ?? functionKeys[key] ?? MainActor.assumeIsolated { typed(key)?.uppercased() } ?? "Key \(key)"
    }

    /// The key that means V while Command is held. Not always the one marked V, on Dvorak for example.
    static var paste: CGKeyCode {
        CGKeyCode((0..<128).first { typed($0, modifiers: cmdKey) == "v" } ?? kVK_ANSI_V)
    }

    private static func typed(_ key: Int, modifiers: Int = 0) -> String? {
        guard let source = TISCopyCurrentASCIICapableKeyboardLayoutInputSource()?.takeRetainedValue(),
              let raw = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(raw).takeUnretainedValue() as Data
        var dead: UInt32 = 0, length = 0, letters = [UniChar](repeating: 0, count: 4)
        let status = data.withUnsafeBytes {
            UCKeyTranslate($0.bindMemory(to: UCKeyboardLayout.self).baseAddress!, UInt16(key), UInt16(kUCKeyActionDisplay),
                           UInt32(modifiers >> 8), UInt32(LMGetKbdType()), OptionBits(kUCKeyTranslateNoDeadKeysMask), &dead, 4, &length, &letters)
        }
        let text = String(utf16CodeUnits: letters, count: length)
        return status == noErr && !text.trimmingCharacters(in: .whitespacesAndNewlines.union(.controlCharacters)).isEmpty ? text : nil
    }
}

/// Shortcuts that work in every app without any permission, using an old but supported part of macOS.
@MainActor enum HotKeys {
    private static var live: [UInt32: (ref: EventHotKeyRef, action: () -> Void)] = [:]
    private static var next: UInt32 = 0
    private static var listening = false

    /// Nil if macOS refused, usually because another app has it.
    static func add(_ shortcut: Shortcut, _ action: @escaping () -> Void) -> UInt32? {
        if !listening {
            var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
            InstallEventHandler(GetApplicationEventTarget(), { _, event, _ in
                var id = EventHotKeyID()
                GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID), nil, MemoryLayout<EventHotKeyID>.size, nil, &id)
                let number = id.id
                MainActor.assumeIsolated { HotKeys.live[number]?.action() }
                return noErr
            }, 1, &pressed, nil, nil)
            listening = true
        }
        next += 1
        var ref: EventHotKeyRef?
        let id = EventHotKeyID(signature: 0x524D_424C /* RMBL */, id: next)
        guard RegisterEventHotKey(shortcut.key, shortcut.modifiers, id, GetApplicationEventTarget(), 0, &ref) == noErr, let ref else { return nil }
        live[next] = (ref, action)
        return next
    }

    static func remove(_ id: UInt32?) {
        if let id, let key = live.removeValue(forKey: id) { UnregisterEventHotKey(key.ref) }
    }
}
