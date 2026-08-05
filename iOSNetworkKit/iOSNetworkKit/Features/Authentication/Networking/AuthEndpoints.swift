import Foundation

extension Endpoint where Response == UserResponse {
    static func register(
        email: String,
        password: String
    ) throws -> Self {
        try .json(
            path: "api/v1/auth/register",
            method: .post,
            body: RegisterRequest(
                email: email,
                password: password
            )
        )
    }

    static func currentUser(accessToken: String) -> Self {
        Self(
            path: "api/v1/auth/me",
            headers: ["Authorization": "Bearer \(accessToken)"]
        )
    }
}

extension Endpoint where Response == AuthResponse {
    static func login(
        email: String,
        password: String
    ) throws -> Self {
        try .json(
            path: "api/v1/auth/login",
            method: .post,
            body: LoginRequest(
                email: email,
                password: password
            )
        )
    }
}
