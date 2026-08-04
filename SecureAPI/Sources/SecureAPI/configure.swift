import NIOSSL
import Fluent
import FluentPostgresDriver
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

    // add migrations
    app.migrations.add(CreateUser())

    // register routes
    try routes(app)
}
