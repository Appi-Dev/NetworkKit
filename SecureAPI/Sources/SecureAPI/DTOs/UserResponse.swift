import Fluent
import struct Foundation.Date
import struct Foundation.UUID
import Vapor

struct UserResponse: Content {
    let id: UUID
    let email: String
    let role: UserRole
    let createdAt: Date?

    init(user: User) throws {
        self.id = try user.requireID()
        self.email = user.email
        self.role = user.role
        self.createdAt = user.createdAt
    }
}
