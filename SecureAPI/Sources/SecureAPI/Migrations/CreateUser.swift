import Fluent

struct CreateUser: AsyncMigration {
    func prepare(on database: any Database) async throws {
        let userRole = try await database.enum("user_role")
            .case("user")
            .case("admin")
            .create()

        try await database.schema(User.schema)
            .id()
            .field("email", .string, .required)
            .field("password_hash", .string, .required)
            .field("role", userRole, .required)
            .field("created_at", .datetime)
            .field("updated_at", .datetime)
            .unique(on: "email")
            .create()
    }

    func revert(on database: any Database) async throws {
        try await database.schema(User.schema).delete()
        try await database.enum("user_role").delete()
    }
}