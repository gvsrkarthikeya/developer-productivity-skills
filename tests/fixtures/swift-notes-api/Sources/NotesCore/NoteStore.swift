import Foundation

public enum StoreError: Error, Equatable {
    case unreadableDataFile(String)
}

/// Keeps the notes in memory and, when a data file is set, writes them to it
/// after every change.
public actor NoteStore {
    public struct Match: Sendable {
        public let note: Note
        public let score: Int
    }

    private var notes: [Int: Note] = [:]
    private var nextID = 1
    private let dataFile: URL?

    public init(dataFile: URL? = nil) throws {
        self.dataFile = dataFile
        guard let dataFile, FileManager.default.fileExists(atPath: dataFile.path) else { return }
        do {
            let saved = try JSONDecoder().decode([Note].self, from: Data(contentsOf: dataFile))
            for note in saved {
                notes[note.id] = note
            }
            nextID = (saved.map(\.id).max() ?? 0) + 1
        } catch {
            throw StoreError.unreadableDataFile("\(dataFile.path): \(error)")
        }
    }

    /// Pinned notes first, then the newest.
    public func all() -> [Note] {
        notes.values.sorted { ($0.isPinned ? 1 : 0, $0.id) > ($1.isPinned ? 1 : 0, $1.id) }
    }

    public func get(_ id: Int) -> Note? {
        notes[id]
    }

    public func create(title: String, body: String, tags: [String], pinned: Bool) throws -> Note {
        let note = Note(id: nextID, title: title, body: body, tags: tags, isPinned: pinned)
        nextID += 1
        notes[note.id] = note
        try save()
        return note
    }

    /// Applies `change` to the note and bumps its revision. Returns nil for an unknown id.
    public func update(_ id: Int, _ change: (inout Note) -> Void) throws -> Note? {
        guard var note = notes[id] else { return nil }
        change(&note)
        note.revision += 1
        notes[id] = note
        try save()
        return note
    }

    public func delete(_ id: Int) throws -> Bool {
        guard notes.removeValue(forKey: id) != nil else { return false }
        try save()
        return true
    }

    /// Scores each note 3 per word found in the title and 1 per word found in
    /// the body (case-insensitive). With no words every note matches with
    /// score 0. Best matches first, then the newest.
    public func search(words: [String], tag: String?) -> [Match] {
        notes.values
            .filter { tag == nil || $0.tags.contains(tag!) }
            .map { note in
                let title = note.title.lowercased()
                let body = note.body.lowercased()
                let score = words.reduce(0) { sum, word in
                    sum + (title.contains(word) ? 3 : 0) + (body.contains(word) ? 1 : 0)
                }
                return Match(note: note, score: score)
            }
            .filter { words.isEmpty || $0.score > 0 }
            .sorted { ($0.score, $0.note.id) > ($1.score, $1.note.id) }
    }

    private func save() throws {
        guard let dataFile else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(notes.values.sorted { $0.id < $1.id })
        try data.write(to: dataFile, options: .atomic)
    }
}
