import Fluent
import Foundation
import Vapor

struct AuthController: RouteCollection {
    func boot(routes: any RoutesBuilder) throws {
        let auth = routes.grouped("auth")
        auth.post("register", use: register)
        auth.post("login", use: login)
    }

    @Sendable
    func register(request: Request) async throws -> UserResponse {
        try RegisterRequest.validate(content: request)
        let input = try request.content.decode(RegisterRequest.self)

        let email = input.email
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        let existingUser = try await User.query(on: request.db)
            .filter(\.$email == email)
            .first()

        guard existingUser == nil else {
            throw Abort(
                .conflict,
                reason: "An account with this email already exists"
            )
        }

        let passwordHash = try await request.password.async.hash(input.password)

        let user = User(
            email: email,
            passwordHash: passwordHash
        )

        try await user.create(on: request.db)

        return try UserResponse(user: user)
    }

    @Sendable
    func login(request: Request) async throws -> UserResponse {
        try LoginRequest.validate(content: request)
        let input = try request.content.decode(LoginRequest.self)

        let email = input.email
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased()

        guard let user = try await User.query(on: request.db)
            .filter(\.$email == email)
            .first()
        else {
            throw Abort(
                .unauthorized,
                reason: "Invalid email or password"
            )
        }

        let passwordIsValid = try await request.password.async.verify(
            input.password,
            created: user.passwordHash
        )

        guard passwordIsValid else {
            throw Abort(
                .unauthorized,
                reason: "Invalid email or password"
            )
        }

        return try UserResponse(user: user)
    }
}
