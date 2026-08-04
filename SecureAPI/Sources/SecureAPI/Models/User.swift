import Fluent
import struct Foundation.Date
import struct Foundation.UUID

enum UserRole: String, Codable, CaseIterable {
    case user
    case admin
}

final class User: Model, @unchecked Sendable {
    static let schema = "users"

    @ID(key: .id)
    var id: UUID?

    @Field(key: "email")
    var email: String

    @Field(key: "password_hash")
    var passwordHash: String

    @Enum(key: "role")
    var role: UserRole

    @Timestamp(key: "created_at", on: .create)
    var createdAt: Date?

    @Timestamp(key: "updated_at", on: .update)
    var updatedAt: Date?

    init() {}

    init(
        id: UUID? = nil,
        email: String,
        passwordHash: String,
        role: UserRole = .user
    ) {
        self.id = id
        self.email = email
        self.passwordHash = passwordHash
        self.role = role
    }
}