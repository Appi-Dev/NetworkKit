nonisolated protocol AuthService: Sendable {
    func register(
        email: String,
        password: String
    ) async throws -> UserResponse

    func login(
        email: String,
        password: String
    ) async throws -> AuthResponse

    func currentUser(accessToken: String) async throws -> UserResponse
}

nonisolated struct LiveAuthService: AuthService {
    private let apiClient: any APIClient

    init(apiClient: any APIClient) {
        self.apiClient = apiClient
    }

    func register(
        email: String,
        password: String
    ) async throws -> UserResponse {
        try await apiClient.send(
            .register(email: email, password: password)
        )
    }

    func login(
        email: String,
        password: String
    ) async throws -> AuthResponse {
        try await apiClient.send(
            .login(email: email, password: password)
        )
    }

    func currentUser(accessToken: String) async throws -> UserResponse {
        try await apiClient.send(
            .currentUser(accessToken: accessToken)
        )
    }
}
