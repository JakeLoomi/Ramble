import CryptoKit
import Foundation
import RambleCore
import Security

/// The Groq key, and the key history is encrypted with, in the Mac's own password store.
enum Keychain {
    struct Problem: LocalizedError {
        let status: OSStatus
        var errorDescription: String? {
            T("Keychain said: {0}", SecCopyErrorMessageString(status, nil) as String? ?? "\(status)")
        }
    }

    private static func item(_ account: String) -> [CFString: Any] { [
        kSecClass: kSecClassGenericPassword,
        kSecAttrService: "Ramble",
        kSecAttrAccount: account,
    ] }

    /// Nil when there is none yet. Throws when there is one but macOS wouldn't hand it over.
    private static func read(_ account: String) throws -> Data? {
        var found: CFTypeRef?
        let status = SecItemCopyMatching(item(account).merging([kSecReturnData: true]) { $1 } as CFDictionary, &found)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = found as? Data else { throw Problem(status: status) }
        return data
    }

    static func load() throws -> String? { try read("Groq API key").map { String(decoding: $0, as: UTF8.self) } }

    static func save(_ key: String) throws {
        let value = [kSecValueData: Data(key.utf8)]
        var status = SecItemUpdate(item("Groq API key") as CFDictionary, value as CFDictionary)
        if status == errSecItemNotFound { status = SecItemAdd(item("Groq API key").merging(value) { $1 } as CFDictionary, nil) }
        guard status == errSecSuccess else { throw Problem(status: status) }
    }

    /// Made the first time it is needed. Only ever added, never replaced, or the history it opens would be lost.
    @Sendable static func historyKey() throws -> SymmetricKey {
        if let data = try read("History key") { return SymmetricKey(data: data) }
        let key = SymmetricKey(size: .bits256)
        let value = [kSecValueData: key.withUnsafeBytes { Data($0) }]
        let status = SecItemAdd(item("History key").merging(value) { $1 } as CFDictionary, nil)
        guard status == errSecSuccess else { throw Problem(status: status) }
        return key
    }
}
