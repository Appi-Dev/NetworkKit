import Fluent
import Foundation
import JWT

struct AccessTokenPayload: JWTPayload {
    static let lifetime: TimeInterval = 15 * 60

    enum CodingKeys: String, CodingKey {
        case subject = "sub"
        case expiration = "exp"
        case issuedAt = "iat"
        case role
    }

    let subject: SubjectClaim
    let expiration: ExpirationClaim
    let issuedAt: IssuedAtClaim
    let role: UserRole

    init(user: User, currentDate: Date = .init()) throws {
        subject = .init(value: try user.requireID().uuidString)
        expiration = .init(
            value: currentDate.addingTimeInterval(Self.lifetime)
        )
        issuedAt = .init(value: currentDate)
        role = user.role
    }

    func verify(using _: some JWTAlgorithm) async throws {
        try expiration.verifyNotExpired()
    }
}