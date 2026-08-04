@testable import SecureAPI
import VaporTesting
import Testing
import Fluent

@Suite("App Tests with DB", .serialized)
struct SecureAPITests {
    private func withApp(_ test: (Application) async throws -> ()) async throws {
        let app = try await Application.make(.testing)
        do {
            try await configure(app)
            try await app.autoMigrate()
            try await test(app)
            try await app.autoRevert()
        } catch {
            try? await app.autoRevert()
            try await app.asyncShutdown()
            throw error
        }
        try await app.asyncShutdown()
    }

    @Test("Test Hello World Route")
    func helloWorld() async throws {
        try await withApp { app in
            try await app.testing().test(.GET, "hello", afterResponse: { res async in
                #expect(res.status == .ok)
                #expect(res.body.string == "Hello, world!")
            })
        }
    }

    @Test("Registering a user")
    func registerUser() async throws {
        try await withApp { app in
            let input = RegisterRequest(
                email: "LEARNER@example.com",
                password: "a-secure-password"
            )

            try await app.testing().test(
                .POST,
                "api/v1/auth/register",
                beforeRequest: { request in
                    try request.content.encode(input)
                },
                afterResponse: { response async throws in
                    #expect(response.status == .ok)

                    let user = try response.content.decode(UserResponse.self)

                    #expect(user.email == "learner@example.com")
                    #expect(user.role == .user)
                }
            )

            let storedUser = try await User.query(on: app.db).first()

            #expect(storedUser != nil)
            #expect(storedUser?.passwordHash != input.password)

            if let storedUser {
                #expect(
                    try Bcrypt.verify(
                        input.password,
                        created: storedUser.passwordHash
                    )
                )
            }
        }
    }

    @Test("Duplicate email is rejected")
    func duplicateEmail() async throws {
        try await withApp { app in
            let input = RegisterRequest(
                email: "learner@example.com",
                password: "a-secure-password"
            )

            try await app.testing().test(
                .POST,
                "api/v1/auth/register",
                beforeRequest: { request in
                    try request.content.encode(input)
                }
            )

            try await app.testing().test(
                .POST,
                "api/v1/auth/register",
                beforeRequest: { request in
                    try request.content.encode(input)
                },
                afterResponse: { response async in
                    #expect(response.status == .conflict)
                }
            )
        }
    }

    @Test("User can login")
    func login() async throws {
        try await withApp { app in
            let password = "a-secure-password"
            let user = try User(
                email: "learner@example.com",
                passwordHash: Bcrypt.hash(password)
            )

            try await user.create(on: app.db)

            let input = LoginRequest(
                email: "LEARNER@example.com",
                password: password
            )

            try await app.testing().test(
                .POST,
                "api/v1/auth/login",
                beforeRequest: { request in
                    try request.content.encode(input)
                },
                afterResponse: { response async throws in
                    #expect(response.status == .ok)

                    let responseUser = try response.content
                        .decode(UserResponse.self)

                    #expect(responseUser.id == user.id)
                    #expect(responseUser.email == user.email)
                }
            )
        }
    }

    @Test("Incorrect password is rejected")
    func incorrectPassword() async throws {
        try await withApp { app in
            let user = try User(
                email: "learner@example.com",
                passwordHash: Bcrypt.hash("correct-password")
            )

            try await user.create(on: app.db)

            let input = LoginRequest(
                email: user.email,
                password: "incorrect-password"
            )

            try await app.testing().test(
                .POST,
                "api/v1/auth/login",
                beforeRequest: { request in
                    try request.content.encode(input)
                },
                afterResponse: { response async in
                    #expect(response.status == .unauthorized)
                }
            )
        }
    }
}
