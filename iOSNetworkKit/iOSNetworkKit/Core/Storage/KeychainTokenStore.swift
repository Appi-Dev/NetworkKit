import Foundation
import Security

nonisolated struct KeychainTokenStore: TokenStore {
    private let service: String
    private let account: String

    init(
        service: String = Bundle.main.bundleIdentifier ?? "iOSNetworkKit",
        account: String = "accessToken"
    ) {
        self.service = service
        self.account = account
    }

    func saveAccessToken(_ token: String) throws {
        let tokenData = Data(token.utf8)
        let query = baseQuery()

        let attributes: [CFString: Any] = [
            kSecValueData: tokenData,
            kSecAttrAccessible: kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        ]

        let updateStatus = SecItemUpdate(
            query as CFDictionary,
            attributes as CFDictionary
        )

        if updateStatus == errSecItemNotFound {
            var newItem = query
            attributes.forEach { newItem[$0.key] = $0.value }

            let addStatus = SecItemAdd(
                newItem as CFDictionary,
                nil
            )

            guard addStatus == errSecSuccess else {
                throw KeychainError.unhandledStatus(addStatus)
            }

            return
        }

        guard updateStatus == errSecSuccess else {
            throw KeychainError.unhandledStatus(updateStatus)
        }
    }

    func readAccessToken() throws -> String? {
        var query = baseQuery()
        query[kSecReturnData] = true
        query[kSecMatchLimit] = kSecMatchLimitOne

        var result: CFTypeRef?

        let status = SecItemCopyMatching(
            query as CFDictionary,
            &result
        )

        if status == errSecItemNotFound {
            return nil
        }

        guard status == errSecSuccess else {
            throw KeychainError.unhandledStatus(status)
        }

        guard
            let tokenData = result as? Data,
            let token = String(data: tokenData, encoding: .utf8)
        else {
            throw KeychainError.invalidData
        }

        return token
    }

    func deleteAccessToken() throws {
        let status = SecItemDelete(
            baseQuery() as CFDictionary
        )

        guard status == errSecSuccess || status == errSecItemNotFound else {
            throw KeychainError.unhandledStatus(status)
        }
    }

    private func baseQuery() -> [CFString: Any] {
        [
            kSecClass: kSecClassGenericPassword,
            kSecAttrService: service,
            kSecAttrAccount: account
        ]
    }
}
