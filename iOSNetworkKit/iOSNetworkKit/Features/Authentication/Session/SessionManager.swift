import Foundation
import Observation

@MainActor
@Observable
final class SessionManager {
    private(set) var state: SessionState = .loading

    private let authService: any AuthService
    private let tokenStore: any TokenStore

    init(
        authService: any AuthService,
        tokenStore: any TokenStore
    ) {
        self.authService = authService
        self.tokenStore = tokenStore
    }

    func restoreSession() async {
        do {
            guard let accessToken = try tokenStore.readAccessToken() else {
                state = .unauthenticated
                return
            }

            let user = try await authService.currentUser(
                accessToken: accessToken
            )

            state = .authenticated(user)
        } catch APIError.server(let statusCode, _) where statusCode == 401 {
            try? tokenStore.deleteAccessToken()
            state = .unauthenticated
        } catch {
            state = .failed(error.localizedDescription)
        }
    }

    func login(
        email: String,
        password: String
    ) async throws {
        let response = try await authService.login(
            email: email,
            password: password
        )

        try tokenStore.saveAccessToken(response.accessToken)
        state = .authenticated(response.user)
    }

    func logout() throws {
        try tokenStore.deleteAccessToken()
        state = .unauthenticated
    }
}

nonisolated enum SessionState: Equatable, Sendable {
    case loading
    case unauthenticated
    case authenticated(UserResponse)
    case failed(String)
}
