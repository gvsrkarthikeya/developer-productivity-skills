import NotesCore
import NotesText
import Vapor

struct NewNote: Content {
    var title: String
    var body: String
    var tags: String?
    var pinned: Bool?
}

struct NoteUpdate: Content {
    var title: String?
    var body: String?
    var tags: String?
    var pinned: Bool?
}

struct NoteRoutes: RouteCollection {
    static let maxTitle = 120
    static let maxBody = 10_000

    let store: NoteStore

    func boot(routes: any RoutesBuilder) throws {
        let notes = routes.grouped("notes")
        notes.get(use: list)
        notes.post(use: create)
        notes.get(":id", use: show)
        notes.put(":id", use: update)
        notes.delete(":id", use: delete)
    }

    @Sendable func list(req: Request) async throws -> [Note] {
        var notes = await store.all()
        if let raw = req.query[String.self, at: "tag"] {
            guard let tag = Tags.normalize(raw) else {
                throw Abort(.badRequest, reason: "invalid tag")
            }
            notes = notes.filter { $0.tags.contains(tag) }
        }
        if req.query[Bool.self, at: "pinned"] == true {
            notes = notes.filter(\.isPinned)
        }
        return notes
    }

    @Sendable func create(req: Request) async throws -> Response {
        let input = try req.content.decode(NewNote.self)
        let title = try Self.checkedTitle(input.title)
        try Self.checkBody(input.body)
        let note = try await store.create(
            title: title, body: input.body, tags: Tags.parse(input.tags ?? ""), pinned: input.pinned ?? false
        )
        let response = try await note.encodeResponse(status: .created, for: req)
        response.headers.replaceOrAdd(name: .location, value: "/notes/\(note.id)")
        return response
    }

    @Sendable func show(req: Request) async throws -> Note {
        guard let id = req.parameters.get("id", as: Int.self), let note = await store.get(id) else {
            throw Abort(.notFound, reason: "note not found")
        }
        return note
    }

    @Sendable func update(req: Request) async throws -> Note {
        guard let id = req.parameters.get("id", as: Int.self) else {
            throw Abort(.notFound, reason: "note not found")
        }
        let input = try req.content.decode(NoteUpdate.self)
        let title = try input.title.map(Self.checkedTitle)
        if let body = input.body {
            try Self.checkBody(body)
        }
        let updated = try await store.update(id) { note in
            if let title { note.title = title }
            if let body = input.body { note.body = body }
            if let tags = input.tags { note.tags = Tags.parse(tags) }
            if let pinned = input.pinned { note.isPinned = pinned }
        }
        guard let updated else {
            throw Abort(.notFound, reason: "note not found")
        }
        return updated
    }

    @Sendable func delete(req: Request) async throws -> HTTPStatus {
        guard let id = req.parameters.get("id", as: Int.self), try await store.delete(id) else {
            throw Abort(.notFound, reason: "note not found")
        }
        return .noContent
    }

    static func checkedTitle(_ raw: String) throws -> String {
        let title = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { throw Abort(.badRequest, reason: "title is required") }
        guard title.count <= maxTitle else {
            throw Abort(.badRequest, reason: "title is longer than \(maxTitle) characters")
        }
        return title
    }

    static func checkBody(_ body: String) throws {
        guard body.count <= maxBody else {
            throw Abort(.payloadTooLarge, reason: "body is longer than \(maxBody) characters")
        }
    }
}
