import Foundation

nonisolated protocol TokenStore: Sendable {
    func saveAccessToken(_ token: String) throws
    func readAccessToken() throws -> String?
    func deleteAccessToken() throws
}
