import Foundation

nonisolated struct Endpoint<Response: Decodable & Sendable>: Sendable {
    let path: String
    let method: HTTPMethod
    let headers: [String: String]
    let body: Data?

    init(
        path: String,
        method: HTTPMethod = .get,
        headers: [String: String] = [:],
        body: Data? = nil
    ) {
        self.path = path
        self.method = method
        self.headers = headers
        self.body = body
    }
}

extension Endpoint {
    static func json<Body: Encodable & Sendable>(
        path: String,
        method: HTTPMethod,
        body: Body,
        headers: [String: String] = [:]
    ) throws -> Self {
        let encodedBody: Data

        do {
            encodedBody = try JSONEncoder().encode(body)
        } catch {
            throw APIError.encoding
        }

        return Self(
            path: path,
            method: method,
            headers: headers,
            body: encodedBody
        )
    }
}
