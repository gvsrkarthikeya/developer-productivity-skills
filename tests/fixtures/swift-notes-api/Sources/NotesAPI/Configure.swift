import NotesCore
import Vapor

extension Note: Content {}

/// Sets up the server address and the routes. Every /notes route needs the
/// X-Api-Key header.
public func configure(_ app: Application, settings: Settings, store: NoteStore) throws {
    app.http.server.configuration.hostname = settings.host
    app.http.server.configuration.port = settings.port

    app.get("health") { _ in
        ["status": "ok"]
    }

    let protected = app.grouped(APIKeyMiddleware(key: settings.apiKey))
    try protected.register(collection: NoteRoutes(store: store))
    try protected.register(collection: SearchRoutes(store: store))
}

struct APIKeyMiddleware: AsyncMiddleware {
    let key: String

    func respond(to request: Request, chainingTo next: any AsyncResponder) async throws -> Response {
        guard request.headers.first(name: "X-Api-Key") == key else {
            throw Abort(.unauthorized, reason: "missing or invalid API key")
        }
        return try await next.respond(to: request)
    }
}
