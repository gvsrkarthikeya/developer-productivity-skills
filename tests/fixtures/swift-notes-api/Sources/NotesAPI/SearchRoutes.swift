import NotesCore
import NotesText
import Vapor

struct SearchHit: Content {
    let id: Int
    let title: String
    let excerpt: String
    let score: Int
}

struct SearchRoutes: RouteCollection {
    let store: NoteStore

    func boot(routes: any RoutesBuilder) throws {
        routes.get("notes", "search", use: search)
    }

    @Sendable func search(req: Request) async throws -> [SearchHit] {
        let limit = min(max(req.query[Int.self, at: "limit"] ?? 20, 1), 50)
        var tag: String?
        if let raw = req.query[String.self, at: "tag"] {
            guard let normalized = Tags.normalize(raw) else {
                throw Abort(.badRequest, reason: "invalid tag")
            }
            tag = normalized
        }
        let words = req.query[String.self, at: "q"]!
            .lowercased()
            .split(whereSeparator: \.isWhitespace)
            .map(String.init)
        let matches = await store.search(words: words, tag: tag)
        return matches.prefix(limit).map { match in
            SearchHit(
                id: match.note.id,
                title: match.note.title,
                excerpt: Excerpt.make(match.note.body),
                score: match.score
            )
        }
    }
}
