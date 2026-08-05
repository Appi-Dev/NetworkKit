import Foundation
import Security

nonisolated enum KeychainError: LocalizedError, Sendable {
    case invalidData
    case unhandledStatus(OSStatus)

    var errorDescription: String? {
        switch self {
        case .invalidData:
            return "The stored access token is invalid."

        case .unhandledStatus(let status):
            return SecCopyErrorMessageString(status, nil) as String?
                ?? "Keychain operation failed with status \(status)."
        }
    }
}
