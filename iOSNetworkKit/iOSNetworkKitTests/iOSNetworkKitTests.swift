import Foundation
import Testing
@testable import iOSNetworkKit

@Suite("Networking", .serialized)

struct iOSNetworkKitTests {
    @Test("JSON endpoint encodes request body")
    func jsonEndpointEncoding() throws {
        let credentials = Credentials(
            email: "learner@example.com",
            password: "a-secure-password"
        )
        
        let endpoint: Endpoint<String> = try .json(
            path: "api/v1/auth/login",
            method: .post,
            body: credentials
        )
        
        #expect(endpoint.path == "api/v1/auth/login")
        #expect(endpoint.method == .post)
        
        let body = try #require(endpoint.body)
        let decodedCredentials = try JSONDecoder().decode(
            Credentials.self,
            from: body
        )
        
        #expect(decodedCredentials == credentials)
    }
    
    @Test("API client builds request and decodes response")
    func apiClientSuccess() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        
        let session = URLSession(configuration: configuration)
        let client = URLSessionAPIClient(
            baseURL: try #require(
                URL(string: "https://example.com")
            ),
            session: session
        )
        
        MockURLProtocol.requestHandler = { request in
            #expect(
                request.url?.absoluteString
                == "https://example.com/api/v1/message"
            )
            #expect(request.httpMethod == "GET")
            #expect(
                request.value(
                    forHTTPHeaderField: "Accept"
                ) == "application/json"
            )
            
            let url = try #require(request.url)
            let response = try #require(
                HTTPURLResponse(
                    url: url,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: [
                        "Content-Type": "application/json"
                    ]
                )
            )
            
            let data = Data(
                #"{"message":"It works!"}"#.utf8
            )
            
            return (response, data)
        }
        
        defer {
            MockURLProtocol.requestHandler = nil
            session.invalidateAndCancel()
        }
        
        let endpoint = Endpoint<MessageResponse>(
            path: "api/v1/message"
        )
        
        let response = try await client.send(endpoint)
        
        #expect(response == MessageResponse(message: "It works!"))
    }
    
    @Test("API client decodes backend error")
    func apiClientServerError() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        
        let session = URLSession(configuration: configuration)
        let client = URLSessionAPIClient(
            baseURL: try #require(
                URL(string: "https://example.com")
            ),
            session: session
        )
        
        MockURLProtocol.requestHandler = { request in
            let url = try #require(request.url)
            let response = try #require(
                HTTPURLResponse(
                    url: url,
                    statusCode: 401,
                    httpVersion: nil,
                    headerFields: [
                        "Content-Type": "application/json"
                    ]
                )
            )
            
            let data = Data(
            """
            {
              "error": true,
              "reason": "Invalid email or password"
            }
            """.utf8
            )
            
            return (response, data)
        }
        
        defer {
            MockURLProtocol.requestHandler = nil
            session.invalidateAndCancel()
        }
        
        do {
            let endpoint = Endpoint<MessageResponse>(
                path: "api/v1/auth/login"
            )
            
            let _: MessageResponse = try await client.send(endpoint)
            
            Issue.record("Expected APIError.server")
        } catch let error as APIError {
            switch error {
            case .server(let statusCode, let message):
                #expect(statusCode == 401)
                #expect(message == "Invalid email or password")
                
            default:
                Issue.record("Expected server error, received \(error)")
            }
        }
    }
    
    @Test("API client rejects malformed response")
    func apiClientDecodingError() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        
        let session = URLSession(configuration: configuration)
        let client = URLSessionAPIClient(
            baseURL: try #require(
                URL(string: "https://example.com")
            ),
            session: session
        )
        
        MockURLProtocol.requestHandler = { request in
            let url = try #require(request.url)
            let response = try #require(
                HTTPURLResponse(
                    url: url,
                    statusCode: 200,
                    httpVersion: nil,
                    headerFields: [
                        "Content-Type": "application/json"
                    ]
                )
            )
            
            return (
                response,
                Data("not-valid-json".utf8)
            )
        }
        
        defer {
            MockURLProtocol.requestHandler = nil
            session.invalidateAndCancel()
        }
        
        do {
            let endpoint = Endpoint<MessageResponse>(
                path: "api/v1/message"
            )
            
            let _: MessageResponse = try await client.send(endpoint)
            
            Issue.record("Expected APIError.decoding")
        } catch let error as APIError {
            switch error {
            case .decoding:
                break
                
            default:
                Issue.record("Expected decoding error, received \(error)")
            }
        }
    }
    
    @Test("API client handles empty success response")
    func apiClientEmptyResponse() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        
        let session = URLSession(configuration: configuration)
        let client = URLSessionAPIClient(
            baseURL: try #require(
                URL(string: "https://example.com")
            ),
            session: session
        )
        
        MockURLProtocol.requestHandler = { request in
            let url = try #require(request.url)
            let response = try #require(
                HTTPURLResponse(
                    url: url,
                    statusCode: 204,
                    httpVersion: nil,
                    headerFields: nil
                )
            )
            
            return (response, Data())
        }
        
        defer {
            MockURLProtocol.requestHandler = nil
            session.invalidateAndCancel()
        }
        
        let endpoint = Endpoint<EmptyResponse>(
            path: "api/v1/auth/logout",
            method: .post
        )
        
        let _: EmptyResponse = try await client.send(endpoint)
    }
    
    @Test("API client maps transport error")
    func apiClientTransportError() async throws {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [MockURLProtocol.self]
        
        let session = URLSession(configuration: configuration)
        let client = URLSessionAPIClient(
            baseURL: try #require(
                URL(string: "https://example.com")
            ),
            session: session
        )
        
        MockURLProtocol.requestHandler = { _ in
            throw URLError(.notConnectedToInternet)
        }
        
        defer {
            MockURLProtocol.requestHandler = nil
            session.invalidateAndCancel()
        }
        
        do {
            let endpoint = Endpoint<MessageResponse>(
                path: "api/v1/message"
            )
            
            let _: MessageResponse = try await client.send(endpoint)
            
            Issue.record("Expected APIError.transport")
        } catch let error as APIError {
            switch error {
            case .transport(let message):
                #expect(!message.isEmpty)
                
            default:
                Issue.record("Expected transport error, received \(error)")
            }
        }
    }
    
    @Test("Registration endpoint matches Vapor contract")
    func registrationEndpoint() throws {
        let endpoint = try Endpoint<UserResponse>.register(
            email: "learner@example.com",
            password: "a-secure-password"
        )
        
        #expect(endpoint.path == "api/v1/auth/register")
        #expect(endpoint.method == .post)
        
        let body = try #require(endpoint.body)
        let json = try #require(
            JSONSerialization.jsonObject(with: body) as? [String: String]
        )
        
        #expect(json["email"] == "learner@example.com")
        #expect(json["password"] == "a-secure-password")
    }
    
    @Test("Login endpoint matches Vapor contract")
    func loginEndpoint() throws {
        let endpoint = try Endpoint<AuthResponse>.login(
            email: "learner@example.com",
            password: "a-secure-password"
        )
        
        #expect(endpoint.path == "api/v1/auth/login")
        #expect(endpoint.method == .post)
        
        let body = try #require(endpoint.body)
        let json = try #require(
            JSONSerialization.jsonObject(with: body) as? [String: String]
        )
        
        #expect(json["email"] == "learner@example.com")
        #expect(json["password"] == "a-secure-password")
    }
    
    @Test("Current user endpoint adds bearer token")
    func currentUserEndpoint() {
        let endpoint = Endpoint<UserResponse>.currentUser(
            accessToken: "signed-token"
        )
        
        #expect(endpoint.path == "api/v1/auth/me")
        #expect(endpoint.method == .get)
        #expect(endpoint.headers["Authorization"] == "Bearer signed-token")
        #expect(endpoint.body == nil)
    }
    
    @Test("Login stores token and authenticates session")
    @MainActor
    func loginCreatesSession() async throws {
        let user = UserResponse(
            id: UUID(),
            email: "learner@example.com",
            role: .user,
            createdAt: nil
        )

        let authService = MockAuthService(
            registerHandler: { _, _ in
                throw TestError.unimplemented
            },
            loginHandler: { email, password in
                #expect(email == "learner@example.com")
                #expect(password == "a-secure-password")

                return AuthResponse(
                    accessToken: "signed-token",
                    tokenType: "Bearer",
                    expiresIn: 900,
                    user: user
                )
            },
            currentUserHandler: { _ in
                throw TestError.unimplemented
            }
        )

        let tokenStore = SpyTokenStore()

        let sessionManager = SessionManager(
            authService: authService,
            tokenStore: tokenStore
        )

        try await sessionManager.login(
            email: "learner@example.com",
            password: "a-secure-password"
        )

        #expect(tokenStore.token == "signed-token")
        #expect(sessionManager.state == .authenticated(user))
    }
    
    @Test("Stored token restores authenticated session")
    @MainActor
    func restoreValidSession() async {
        let user = UserResponse(
            id: UUID(),
            email: "learner@example.com",
            role: .user,
            createdAt: nil
        )

        let authService = MockAuthService(
            registerHandler: { _, _ in
                throw TestError.unimplemented
            },
            loginHandler: { _, _ in
                throw TestError.unimplemented
            },
            currentUserHandler: { token in
                #expect(token == "stored-token")
                return user
            }
        )

        let tokenStore = SpyTokenStore(token: "stored-token")

        let sessionManager = SessionManager(
            authService: authService,
            tokenStore: tokenStore
        )

        await sessionManager.restoreSession()

        #expect(sessionManager.state == .authenticated(user))
        #expect(tokenStore.token == "stored-token")
    }
    
    @Test("Unauthorized token clears session")
    @MainActor
    func expiredTokenClearsSession() async {
        let authService = MockAuthService(
            registerHandler: { _, _ in
                throw TestError.unimplemented
            },
            loginHandler: { _, _ in
                throw TestError.unimplemented
            },
            currentUserHandler: { _ in
                throw APIError.server(
                    statusCode: 401,
                    message: "Unauthorized"
                )
            }
        )

        let tokenStore = SpyTokenStore(token: "expired-token")

        let sessionManager = SessionManager(
            authService: authService,
            tokenStore: tokenStore
        )

        await sessionManager.restoreSession()

        #expect(sessionManager.state == .unauthenticated)
        #expect(tokenStore.token == nil)
    }
    
    @Test("Network failure preserves stored token")
    @MainActor
    func networkFailurePreservesToken() async {
        let authService = MockAuthService(
            registerHandler: { _, _ in
                throw TestError.unimplemented
            },
            loginHandler: { _, _ in
                throw TestError.unimplemented
            },
            currentUserHandler: { _ in
                throw APIError.transport("No internet connection")
            }
        )

        let tokenStore = SpyTokenStore(token: "valid-token")

        let sessionManager = SessionManager(
            authService: authService,
            tokenStore: tokenStore
        )

        await sessionManager.restoreSession()

        #expect(tokenStore.token == "valid-token")

        guard case .failed(let message) = sessionManager.state else {
            Issue.record("Expected failed session state")
            return
        }

        #expect(!message.isEmpty)
    }
    
    @Test("Logout removes token and session")
    @MainActor
    func logoutClearsSession() throws {
        let authService = MockAuthService(
            registerHandler: { _, _ in
                throw TestError.unimplemented
            },
            loginHandler: { _, _ in
                throw TestError.unimplemented
            },
            currentUserHandler: { _ in
                throw TestError.unimplemented
            }
        )

        let tokenStore = SpyTokenStore(token: "stored-token")

        let sessionManager = SessionManager(
            authService: authService,
            tokenStore: tokenStore
        )

        try sessionManager.logout()

        #expect(tokenStore.token == nil)
        #expect(sessionManager.state == .unauthenticated)
    }
}

private nonisolated struct Credentials:
    Codable,
    Equatable,
    Sendable
{
    let email: String
    let password: String
}

private nonisolated struct MessageResponse:
    Decodable,
    Equatable,
    Sendable
{
    let message: String
}

private nonisolated enum TestError: Error {
    case unimplemented
}

private nonisolated final class SpyTokenStore:
    TokenStore,
    @unchecked Sendable
{
    private let lock = NSLock()
    private var storedToken: String?

    init(token: String? = nil) {
        storedToken = token
    }

    var token: String? {
        lock.withLock { storedToken }
    }

    func saveAccessToken(_ token: String) throws {
        lock.withLock {
            storedToken = token
        }
    }

    func readAccessToken() throws -> String? {
        lock.withLock { storedToken }
    }

    func deleteAccessToken() throws {
        lock.withLock {
            storedToken = nil
        }
    }
}

private nonisolated struct MockAuthService: AuthService {
    let registerHandler:
        @Sendable (String, String) async throws -> UserResponse

    let loginHandler:
        @Sendable (String, String) async throws -> AuthResponse

    let currentUserHandler:
        @Sendable (String) async throws -> UserResponse

    func register(
        email: String,
        password: String
    ) async throws -> UserResponse {
        try await registerHandler(email, password)
    }

    func login(
        email: String,
        password: String
    ) async throws -> AuthResponse {
        try await loginHandler(email, password)
    }

    func currentUser(
        accessToken: String
    ) async throws -> UserResponse {
        try await currentUserHandler(accessToken)
    }
}
