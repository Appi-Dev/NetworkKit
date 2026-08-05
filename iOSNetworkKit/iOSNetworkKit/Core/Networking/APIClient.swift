import Foundation

nonisolated protocol APIClient: Sendable {
    func send<Response: Decodable & Sendable>(
        _ endpoint: Endpoint<Response>
    ) async throws -> Response
}
