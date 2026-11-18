import Foundation
import Security

final class LocalStorage {
    private let defaults = UserDefaults.standard
    private let sortKey = "catalog.isAscending"

    private let credentialsQuery: [String: Any] = [
        kSecClass as String: kSecClassGenericPassword,
        kSecAttrService as String: "ru.mephi.ios-lab1",
        kSecAttrAccount as String: "local-credentials"
    ]

    var isAscending: Bool {
        get {
            defaults.object(forKey: sortKey) as? Bool ?? true
        }
        set {
            defaults.set(newValue, forKey: sortKey)
        }
    }

    func saveCredentials(_ credentials: Credentials) throws {
        var query = credentialsQuery
        query[kSecValueData as String] = try JSONEncoder().encode(credentials)

        let status = SecItemAdd(query as CFDictionary, nil)
        guard status == errSecSuccess else {
            throw LocalStorageError.keychain(status)
        }
    }

    func loadCredentials() throws -> Credentials? {
        var query = credentialsQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            return nil
        }
        guard status == errSecSuccess else {
            throw LocalStorageError.keychain(status)
        }
        guard let data = result as? Data else {
            throw LocalStorageError.keychain(errSecDecode)
        }

        return try JSONDecoder().decode(Credentials.self, from: data)
    }

    func clear() throws {
        let status = SecItemDelete(credentialsQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw LocalStorageError.keychain(status)
        }

        defaults.removeObject(forKey: sortKey)
    }
}

private enum LocalStorageError: LocalizedError {
    case keychain(OSStatus)

    var errorDescription: String? {
        switch self {
        case .keychain(let status):
            return "Ошибка локального хранилища (\(status))."
        }
    }
}
