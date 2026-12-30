import Foundation
import Security

protocol SessionStorage: Sendable {
    func read() async throws -> Data?
    func write(_ data: Data) async throws
    func remove() async throws
}

// Keep the session out of SwiftData, exports and iCloud Keychain. The ad-hoc
// Mac target uses its login keychain without requiring a paid signing team.
actor SessionKeychain: SessionStorage {
    private let service: String
    private let account: String

    init(project: CloudProject) {
        service = (Bundle.main.bundleIdentifier ?? "SlateTests") + ".session"
        account = project.ref
    }

    private var item: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service,
         kSecAttrAccount as String: account,
         kSecAttrSynchronizable as String: false]
    }

    func read() throws -> Data? {
        var query = item
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { return nil }
        guard status == errSecSuccess, let data = result as? Data else { throw StorageError(status) }
        return data
    }

    func write(_ data: Data) throws {
        let values = [kSecValueData as String: data]
        var status = SecItemUpdate(item as CFDictionary, values as CFDictionary)
        if status == errSecItemNotFound {
            var attributes = item
            attributes[kSecValueData as String] = data
            #if os(iOS)
            attributes[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
            #endif
            status = SecItemAdd(attributes as CFDictionary, nil)
        }
        guard status == errSecSuccess else { throw StorageError(status) }
    }

    func remove() throws {
        let status = SecItemDelete(item as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else { throw StorageError(status) }
    }

    private struct StorageError: LocalizedError {
        let status: OSStatus
        init(_ status: OSStatus) { self.status = status }
        var errorDescription: String? {
            "Couldn’t access the saved Slate login. Unlock this device and try again. Keychain error \(status)."
        }
    }
}
