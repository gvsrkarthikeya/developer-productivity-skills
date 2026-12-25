import Foundation
@testable import NotesCore
import XCTest

final class NoteStoreTests: XCTestCase {
    func testCreateUpdateDelete() async throws {
        let store = try NoteStore()
        let note = try await store.create(title: "Groceries", body: "milk", tags: ["home"], pinned: false)
        XCTAssertEqual(note.id, 1)
        XCTAssertEqual(note.revision, 1)

        let updated = try await store.update(1) { $0.body = "milk, eggs" }
        XCTAssertEqual(updated?.body, "milk, eggs")
        XCTAssertEqual(updated?.revision, 2)

        let missing = try await store.update(9) { $0.title = "x" }
        XCTAssertNil(missing)
        let deleted = try await store.delete(1)
        XCTAssertTrue(deleted)
        let deletedAgain = try await store.delete(1)
        XCTAssertFalse(deletedAgain)
    }

    func testPinnedNotesComeFirst() async throws {
        let store = try NoteStore()
        _ = try await store.create(title: "a", body: "", tags: [], pinned: true)
        _ = try await store.create(title: "b", body: "", tags: [], pinned: false)
        _ = try await store.create(title: "c", body: "", tags: [], pinned: false)
        let ids = await store.all().map(\.id)
        XCTAssertEqual(ids, [1, 3, 2])
    }

    func testSearchScoresTitleAboveBody() async throws {
        let store = try NoteStore()
        _ = try await store.create(title: "Trip plan", body: "book the train", tags: ["travel"], pinned: false)
        _ = try await store.create(title: "Train times", body: "07:40 and 08:10", tags: ["travel"], pinned: false)
        _ = try await store.create(title: "Recipes", body: "soup", tags: ["home"], pinned: false)

        let matches = await store.search(words: ["train"], tag: nil)
        XCTAssertEqual(matches.map(\.note.id), [2, 1])
        XCTAssertEqual(matches.map(\.score), [3, 1])

        let tagged = await store.search(words: [], tag: "travel")
        XCTAssertEqual(tagged.map(\.note.id), [2, 1])
    }

    func testNotesAreSavedAndLoaded() async throws {
        let file = FileManager.default.temporaryDirectory
            .appendingPathComponent("notes-\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: file) }

        let store = try NoteStore(dataFile: file)
        _ = try await store.create(title: "Keep", body: "this", tags: ["a"], pinned: true)

        let reloaded = try NoteStore(dataFile: file)
        let notes = await reloaded.all()
        XCTAssertEqual(notes, [Note(id: 1, title: "Keep", body: "this", tags: ["a"], isPinned: true)])
        let next = try await reloaded.create(title: "Next", body: "", tags: [], pinned: false)
        XCTAssertEqual(next.id, 2)
    }
}
