import Foundation
import Security
import OSLog

/// Minimal `Sendable` wrapper around macOS Keychain for storing session cookie data.
/// Uses `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` so cookies are encrypted at rest
/// and excluded from iCloud Keychain / unencrypted backups.
nonisolated struct SecureSessionStore: Sendable {
    static let shared = SecureSessionStore()

    let service: String
    let account: String
    private static let log = Logger(subsystem: "viora", category: "Session")

    init(service: String = "viora.session", account: String = "youtube-session") {
        self.service = service
        self.account = account
    }

    private var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]
    }

    func load() -> Data? {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        guard status == errSecSuccess else {
            if status != errSecItemNotFound {
                Self.log.error("Keychain read failed (status \(status))")
            }
            return nil
        }
        return result as? Data
    }

    @discardableResult
    func save(_ data: Data) -> Bool {
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        var status = SecItemUpdate(baseQuery as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var item = baseQuery
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            status = SecItemAdd(item as CFDictionary, nil)
        }
        if status != errSecSuccess {
            Self.log.error("Keychain save failed (status \(status))")
            return false
        }
        return true
    }

    func delete() {
        let status = SecItemDelete(baseQuery as CFDictionary)
        if status != errSecSuccess && status != errSecItemNotFound {
            Self.log.error("Keychain delete failed (status \(status))")
        }
    }
}
