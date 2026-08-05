import Foundation

nonisolated struct RegisterRequest: Encodable, Sendable {
    let email: String
    let password: String
}

nonisolated struct LoginRequest: Encodable, Sendable {
    let email: String
    let password: String
}

nonisolated struct AuthResponse: Decodable, Sendable {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int
    let user: UserResponse
}

nonisolated struct UserResponse: Decodable, Sendable, Equatable {
    let id: UUID
    let email: String
    let role: UserRole
    let createdAt: Date?
}

nonisolated enum UserRole: String, Decodable, Sendable {
    case user
    case admin
}
