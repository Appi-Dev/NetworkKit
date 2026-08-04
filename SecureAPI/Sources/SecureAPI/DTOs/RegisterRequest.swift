import Vapor

struct RegisterRequest: Content, Validatable {
    let email: String
    let password: String

    static func validations(_ validations: inout Validations) {
        validations.add("email", as: String.self, is: .email)
        validations.add(
            "password",
            as: String.self,
            is: .count(12...128)
        )
    }
}
