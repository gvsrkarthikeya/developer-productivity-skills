import Foundation
import NotesAPI
import NotesCore
import Vapor

let configPath = ProcessInfo.processInfo.environment["NOTES_CONFIG"] ?? "config/notes.json"
let settings: Settings
let store: NoteStore
do {
    settings = try Settings.load(path: configPath)
    store = try NoteStore(dataFile: settings.dataFile.map { URL(fileURLWithPath: $0) })
} catch {
    FileHandle.standardError.write(Data("cannot start: \(error)\n".utf8))
    exit(2)
}

let app = try await Application.make(.detect())
do {
    try configure(app, settings: settings, store: store)
    try await app.execute()
} catch {
    app.logger.report(error: error)
    try? await app.asyncShutdown()
    throw error
}
try await app.asyncShutdown()
