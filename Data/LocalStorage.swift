import Foundation
import Security

final class LocalStorage {
    private let defaults = UserDefaults.standard
    private let sortKey = "catalog.isAscending"
    private let profileDirectory = URL.applicationSupportDirectory.appendingPathComponent("Profile")
    private var profileURL: URL { profileDirectory.appendingPathComponent("profile.json") }
    private var photoURL: URL { profileDirectory.appendingPathComponent("photo") }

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
            throw LocalStorageError(status: status)
        }
    }

    func loadCredentials() throws -> Credentials? {
        var query = credentialsQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne

        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound {
            // Если сброс прервался после удаления записи Keychain, завершаем его до регистрации.
            try clearProfileData()
            return nil
        }
        guard status == errSecSuccess else {
            throw LocalStorageError(status: status)
        }
        guard let data = result as? Data else {
            throw LocalStorageError(status: errSecDecode)
        }

        return try JSONDecoder().decode(Credentials.self, from: data)
    }

    func loadProfile() throws -> Profile {
        if !FileManager.default.fileExists(atPath: profileURL.path) {
            try FileManager.default.createDirectory(at: profileDirectory, withIntermediateDirectories: true)
            let profile = Profile()
            try saveProfile(profile)
            return profile
        }

        let data = try Data(contentsOf: profileURL)
        return try JSONDecoder().decode(Profile.self, from: data)
    }

    func saveProfile(_ profile: Profile) throws {
        let data = try JSONEncoder().encode(profile)
        try data.write(to: profileURL, options: .atomic)
    }

    func loadPhoto() throws -> Data? {
        guard FileManager.default.fileExists(atPath: photoURL.path) else { return nil }
        return try Data(contentsOf: photoURL, options: .mappedIfSafe)
    }

    func savePhoto(_ data: Data) throws {
        try data.write(to: photoURL, options: .atomic)
    }

    func clear() throws {
        let status = SecItemDelete(credentialsQuery as CFDictionary)
        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw LocalStorageError(status: status)
        }

        try clearProfileData()
    }

    private func clearProfileData() throws {
        if FileManager.default.fileExists(atPath: profileDirectory.path) {
            try FileManager.default.removeItem(at: profileDirectory)
        }
        defaults.removeObject(forKey: sortKey)
    }
}

private struct LocalStorageError: LocalizedError {
    let status: OSStatus

    var errorDescription: String? {
        "Ошибка локального хранилища (\(status))."
    }
}
