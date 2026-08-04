import Vapor

struct AuthResponse: Content {
    let accessToken: String
    let tokenType: String
    let expiresIn: Int
    let user: UserResponse

    init(accessToken: String, user: User) throws {
        self.accessToken = accessToken
        self.tokenType = "Bearer"
        self.expiresIn = Int(AccessTokenPayload.lifetime)
        self.user = try UserResponse(user: user)
    }
}