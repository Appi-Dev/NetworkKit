import Fluent
import FluentPostgresDriver
import JWT
import NIOSSL
import Vapor

/// configures your application
func configure(_ app: Application) async throws {
    // uncomment to serve files from /Public folder
    // app.middleware.use(FileMiddleware(publicDirectory: app.directory.publicDirectory))

    let databaseName: String

    if app.environment == .testing {
        databaseName = Environment.get("TEST_DATABASE_NAME")
            ?? "vapor_test_database"
    } else {
        databaseName = Environment.get("DATABASE_NAME")
            ?? "vapor_database"
    }
    app.databases.use(DatabaseConfigurationFactory.postgres(configuration: .init(
        hostname: Environment.get("DATABASE_HOST") ?? "localhost",
        port: Environment.get("DATABASE_PORT").flatMap(Int.init(_:)) ?? SQLPostgresConfiguration.ianaPortNumber,
        username: Environment.get("DATABASE_USERNAME") ?? "vapor_username",
        password: Environment.get("DATABASE_PASSWORD") ?? "vapor_password",
        database: databaseName,
        tls: .prefer(try .init(configuration: .clientDefault)))
    ), as: .psql)

    guard let jwtSecret = Environment.get("JWT_SECRET"),
          jwtSecret.utf8.count >= 32
    else {
        throw Abort(
            .internalServerError,
            reason: "JWT_SECRET must contain at least 32 bytes"
        )
    }

    await app.jwt.keys.add(
        hmac: .init(from: jwtSecret),
        digestAlgorithm: .sha256
    )

    // add migrations
    app.migrations.add(CreateUser())

    // register routes
    try routes(app)
}
