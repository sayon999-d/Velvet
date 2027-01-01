import Foundation
import Security
import OSLog

/// Lightweight metadata index for a saved Google/YouTube account.
nonisolated struct AccountProfile: Codable, Hashable, Identifiable, Sendable {
    let id: String
    var displayName: String
    var email: String?
    var avatarURL: URL?
    var activePageId: String?
    var authUser: String

    init(id: String = UUID().uuidString, displayName: String, email: String? = nil,
         avatarURL: URL? = nil, activePageId: String? = nil, authUser: String = "0") {
        self.id = id
        self.displayName = displayName
        self.email = email
        self.avatarURL = avatarURL
        self.activePageId = activePageId
        self.authUser = authUser
    }
}

/// Minimal `Sendable` wrapper around macOS Keychain for storing session cookie data.
/// Uses `kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly` so cookies are encrypted at rest
/// and excluded from iCloud Keychain / unencrypted backups.
nonisolated struct SecureSessionStore: Sendable {
    static let shared = SecureSessionStore()
    private static let profilesAccount = "account-profiles"
    private static let activeAccountKey = "active-account-id"

    let service: String
    let account: String
    private static let log = Logger(subsystem: "viora", category: "Session")

    init(service: String = "viora.session", account: String = "youtube-session") {
        self.service = service
        self.account = account
    }

    private func query(for accountName: String) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: accountName,
        ]
    }

    func load() -> Data? { load(account: account) }

    func load(account accountName: String) -> Data? {
        var q = query(for: accountName)
        q[kSecReturnData as String] = true
        q[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: AnyObject?
        let status = SecItemCopyMatching(q as CFDictionary, &result)
        guard status == errSecSuccess else {
            if status != errSecItemNotFound {
                Self.log.error("Keychain read failed (status \(status))")
            }
            return nil
        }
        return result as? Data
    }

    @discardableResult
    func save(_ data: Data) -> Bool { save(data, account: account) }

    @discardableResult
    func save(_ data: Data, account accountName: String) -> Bool {
        let base = query(for: accountName)
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
        ]
        var status = SecItemUpdate(base as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var item = base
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

    func delete() { delete(account: account) }

    func delete(account accountName: String) {
        let status = SecItemDelete(query(for: accountName) as CFDictionary)
        if status != errSecSuccess && status != errSecItemNotFound {
            Self.log.error("Keychain delete failed (status \(status))")
        }
    }

    // MARK: - Multi-account index

    func loadProfiles() -> [AccountProfile] {
        guard let data = load(account: Self.profilesAccount),
              let profiles = try? JSONDecoder().decode([AccountProfile].self, from: data) else {
            return []
        }
        return profiles
    }

    @discardableResult
    func saveProfiles(_ profiles: [AccountProfile]) -> Bool {
        guard let data = try? JSONEncoder().encode(profiles) else { return false }
        return save(data, account: Self.profilesAccount)
    }

    func loadActiveAccountID() -> String? {
        guard let data = load(account: Self.activeAccountKey) else { return nil }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    func saveActiveAccountID(_ id: String?) -> Bool {
        guard let id else {
            delete(account: Self.activeAccountKey)
            return true
        }
        return save(Data(id.utf8), account: Self.activeAccountKey)
    }
}
