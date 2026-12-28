@testable import NotesAPI
import NotesCore
import XCTVapor

final class RoutesTests: XCTestCase {
    var app: Application!
    let key: HTTPHeaders = ["X-Api-Key": "test-key"]

    override func setUp() async throws {
        app = try await Application.make(.testing)
        try configure(app, settings: Settings(apiKey: "test-key"), store: NoteStore())
    }

    override func tearDown() async throws {
        try await app.asyncShutdown()
        app = nil
    }

    private func post(_ json: String) async throws -> XCTHTTPResponse {
        var headers = key
        headers.contentType = .json
        return try await app.sendRequest(.POST, "notes", headers: headers, body: ByteBuffer(string: json))
    }

    func testHealthNeedsNoKey() async throws {
        try await app.test(.GET, "health") { res async in
            XCTAssertEqual(res.status, .ok)
            XCTAssertEqual(res.body.string, #"{"status":"ok"}"#)
        }
    }

    func testNotesNeedTheKey() async throws {
        try await app.test(.GET, "notes") { res async in
            XCTAssertEqual(res.status, .unauthorized)
            XCTAssertContains(res.body.string, "missing or invalid API key")
        }
    }

    func testCreateShowUpdateDelete() async throws {
        let created = try await post(#"{"title": " Trip ", "body": "book the train", "tags": "Travel, #rail"}"#)
        XCTAssertEqual(created.status, .created)
        XCTAssertEqual(created.headers.first(name: .location), "/notes/1")
        let note = try created.content.decode(Note.self)
        XCTAssertEqual(note, Note(id: 1, title: "Trip", body: "book the train", tags: ["travel", "rail"]))

        try await app.test(.GET, "notes/1", headers: key) { res async throws in
            XCTAssertEqual(try res.content.decode(Note.self), note)
        }
        try await app.test(.PUT, "notes/1", headers: key, beforeRequest: { req async throws in
            try req.content.encode(["pinned": true])
        }) { res async throws in
            let updated = try res.content.decode(Note.self)
            XCTAssertTrue(updated.isPinned)
            XCTAssertEqual(updated.revision, 2)
        }
        try await app.test(.DELETE, "notes/1", headers: key) { res async in
            XCTAssertEqual(res.status, .noContent)
        }
        try await app.test(.GET, "notes/1", headers: key) { res async in
            XCTAssertEqual(res.status, .notFound)
        }
    }

    func testRejectsEmptyTitle() async throws {
        let res = try await post(#"{"title": "  ", "body": "x"}"#)
        XCTAssertEqual(res.status, .badRequest)
        XCTAssertContains(res.body.string, "title is required")
    }

    func testListFiltersByTag() async throws {
        _ = try await post(#"{"title": "Trip", "body": "", "tags": "travel"}"#)
        _ = try await post(#"{"title": "Soup", "body": "", "tags": "home"}"#)
        try await app.test(.GET, "notes?tag=%23Travel", headers: key) { res async throws in
            XCTAssertEqual(try res.content.decode([Note].self).map(\.title), ["Trip"])
        }
        try await app.test(.GET, "notes?tag=a%20b", headers: key) { res async in
            XCTAssertEqual(res.status, .badRequest)
        }
    }

    func testSearchFindsWords() async throws {
        _ = try await post(#"{"title": "Trip plan", "body": "book the train", "tags": "travel"}"#)
        _ = try await post(#"{"title": "Train times", "body": "07:40", "tags": "travel"}"#)
        try await app.test(.GET, "notes/search?q=Train&limit=5", headers: key) { res async throws in
            XCTAssertEqual(res.status, .ok)
            let hits = try res.content.decode([SearchHit].self)
            XCTAssertEqual(hits.map(\.id), [2, 1])
            XCTAssertEqual(hits.first?.excerpt, "07:40")
        }
    }
}
