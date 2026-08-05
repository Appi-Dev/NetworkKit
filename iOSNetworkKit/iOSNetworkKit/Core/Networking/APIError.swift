import Foundation

nonisolated enum APIError: Error, LocalizedError, Sendable {
    case invalidURL
    case invalidResponse
    case transport(String)
    case server(statusCode: Int, message: String?)
    case decoding
    case encoding

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            "The request URL is invalid."

        case .invalidResponse:
            "The server returned an invalid response."

        case .transport(let message):
            message

        case .server(_, let message):
            message ?? "The server could not complete the request."

        case .decoding:
            "The server response could not be read."

        case .encoding:
            "The request could not be created."
        }
    }
}
