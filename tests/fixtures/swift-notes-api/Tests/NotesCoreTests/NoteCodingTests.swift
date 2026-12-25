import Foundation
import NotesCore
import XCTest

final class NoteCodingTests: XCTestCase {
    func testDecodesStoredNote() throws {
        let json = #"{"id": 4, "title": "Ideas", "body": "more tests", "tags": ["work"], "pinned": true, "revision": 3}"#
        let note = try JSONDecoder().decode(Note.self, from: Data(json.utf8))
        XCTAssertEqual(note, Note(id: 4, title: "Ideas", body: "more tests", tags: ["work"], isPinned: true, revision: 3))
    }

    func testEncodesPinnedKey() throws {
        let encoder = JSONEncoder()
        encoder.outputFormatting = .sortedKeys
        let data = try encoder.encode(Note(id: 1, title: "t", body: "b"))
        XCTAssertEqual(
            String(decoding: data, as: UTF8.self),
            #"{"body":"b","id":1,"pinned":false,"revision":1,"tags":[],"title":"t"}"#
        )
    }

    func testSettingsDefaultsAndChecks() throws {
        let settings = try JSONDecoder().decode(Settings.self, from: Data(#"{"api_key": "k"}"#.utf8))
        XCTAssertEqual(settings.host, "127.0.0.1")
        XCTAssertEqual(settings.port, 8087)
        XCTAssertNil(settings.dataFile)

        XCTAssertThrowsError(try JSONDecoder().decode(Settings.self, from: Data(#"{"port": 80}"#.utf8))) {
            XCTAssertEqual($0 as? SettingsError, .missingAPIKey)
        }
        XCTAssertThrowsError(
            try JSONDecoder().decode(Settings.self, from: Data(#"{"api_key": "k", "port": 0}"#.utf8))
        ) {
            XCTAssertEqual($0 as? SettingsError, .invalidPort(0))
        }
    }
}
