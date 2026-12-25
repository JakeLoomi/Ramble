import Foundation
import Security

/// The Groq key, in the Mac's own password store.
enum Keychain {
    struct Problem: LocalizedError {
        let status: OSStatus
        var errorDescription: String? {
            "Keychain said: " + (SecCopyErrorMessageString(status, nil) as String? ?? "error \(status)")
        }
    }

    private static var item: [CFString: Any] { [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "Ramble",
        kSecAttrAccount: "Groq API key",
    ] }

    /// Nil when there is no key yet. Throws when there is one but macOS wouldn't hand it over.
    static func load() throws -> String? {
        var found: CFTypeRef?
        let status = SecItemCopyMatching(item.merging([kSecReturnData: true]) { $1 } as CFDictionary, &found)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = found as? Data else { throw Problem(status: status) }
        return String(decoding: data, as: UTF8.self)
    }

    static func save(_ key: String) throws {
        let value = [kSecValueData: Data(key.utf8)]
        var status = SecItemUpdate(item as CFDictionary, value as CFDictionary)
        if status == errSecItemNotFound { status = SecItemAdd(item.merging(value) { $1 } as CFDictionary, nil) }
        guard status == errSecSuccess else { throw Problem(status: status) }
    }
}
