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
