import Foundation
import CryptoKit
import SwiftData

// One small, ordered film is the transaction boundary. File bytes stay outside SwiftData.
// The minimal schema is kept as a migration fixture. Phase 1 never wrote a store.
enum BaselineSchema: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [LocalFilm.self] }

    @Model final class LocalFilm {
        @Attribute(.unique) var key: String
        var payload: Data

        init(payload: Data) {
            key = "current"
            self.payload = payload
        }
    }
}

enum LocalSchema: VersionedSchema {
    static var versionIdentifier = Schema.Version(2, 0, 0)
    static var models: [any PersistentModel.Type] { [LocalFilm.self] }

    @Model final class LocalFilm {
        @Attribute(.unique) var key: String
        var payload: Data
        var previous: Data?
        var generation: Int = 0
        var pending: Bool = false
        var baseRevision: Int?

        init(payload: Data) {
            key = "current"
            self.payload = payload
        }
    }
}

enum ScriptSchema: VersionedSchema {
    static var versionIdentifier = Schema.Version(3, 0, 0)
    static var models: [any PersistentModel.Type] { [LocalSchema.LocalFilm.self, ScriptHistory.self] }

    // The existence of this row also records that the private initial import was handled.
    @Model final class ScriptHistory {
        @Attribute(.unique) var key: String
        var previous: Data?
        init() { key = "script" }
    }
}

enum TransferSchema: VersionedSchema {
    static var versionIdentifier = Schema.Version(4, 0, 0)
    static var models: [any PersistentModel.Type] {
        [LocalSchema.LocalFilm.self, ScriptSchema.ScriptHistory.self, Journal.self]
    }

    @Model final class Journal {
        @Attribute(.unique) var key: String
        var metadata: Data
        var beforeSync: Data?
        init(metadata: Data) {
            key = "cloud"
            self.metadata = metadata
        }
    }
}

struct TransferState: Codable, Equatable {
    struct Attempt: Codable, Equatable {
        let id: UUID
        let generation: Int
        let digest: String
    }
    var scope: String?
    var accepted: UUID?
    var attempt: Attempt?
    var edited: Date?
}

enum LocalMigration: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [BaselineSchema.self, LocalSchema.self, ScriptSchema.self, TransferSchema.self] }
    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: BaselineSchema.self, toVersion: LocalSchema.self),
         .lightweight(fromVersion: LocalSchema.self, toVersion: ScriptSchema.self),
         .lightweight(fromVersion: ScriptSchema.self, toVersion: TransferSchema.self)]
    }
}

extension Data {
    var digest: String {
        SHA256.hash(data: self).map { String(format: "%02x", $0) }.joined()
    }
}

struct FilmPayload: Codable {
    let version: Int
    let film: Film

    static func encode(_ film: Film) throws -> Data {
        try film.validate()
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(FilmPayload(version: 1, film: film))
    }

    static func decode(_ data: Data) throws -> Film {
        struct Header: Decodable { let version: Int }
        let decoder = JSONDecoder()
        guard try decoder.decode(Header.self, from: data).version == 1 else { throw FilmError.unsupported }
        let film = try decoder.decode(FilmPayload.self, from: data).film
        try film.validate()
        return film
    }
}

// Portable, self-contained export. Keep device-only state and paths out of the archive.
struct FilmBackup: Codable {
    let payload: Data
    let checksum: String
    let attachments: [String: Data]

    func unpack() throws -> Film {
        guard checksum == payload.digest else { throw FilmError.damaged }
        let film = try FilmPayload.decode(payload)
        guard Set(attachments.keys) == Set(film.files.map(\.sha256)) else { throw FilmError.invalidFile }
        for file in film.files {
            guard let bytes = attachments[file.sha256], bytes.count == file.size, bytes.digest == file.sha256
            else { throw FilmError.invalidFile }
        }
        return film
    }
}

struct FilmFiles {
    let directory: URL

    func store(_ bytes: Data, kind: FilmFile.Kind) throws -> FilmFile {
        let file = FilmFile(id: UUID(), kind: kind, size: bytes.count, sha256: bytes.digest)
        try materialize(bytes, as: file)
        return file
    }

    // Only computed digests become paths. Renaming a document never moves its contents.
    func materialize(_ bytes: Data, as file: FilmFile) throws {
        let digest = bytes.digest
        guard digest == file.sha256, bytes.count == file.size else { throw FilmError.invalidFile }
        let url = directory.appendingPathComponent(digest)
        if FileManager.default.fileExists(atPath: url.path), (try? read(file)) != nil { return }
        try bytes.write(to: url, options: .atomic)
        _ = try read(file)
    }

    func read(_ file: FilmFile) throws -> Data {
        guard file.sha256.count == 64, file.sha256.allSatisfy(\.isHexDigit) else { throw FilmError.invalidFile }
        let bytes = try Data(contentsOf: directory.appendingPathComponent(file.sha256))
        guard bytes.count == file.size, bytes.digest == file.sha256 else { throw FilmError.invalidFile }
        return bytes
    }
}

@MainActor
final class LocalStore {
    typealias Record = LocalSchema.LocalFilm
    typealias History = ScriptSchema.ScriptHistory
    private let container: ModelContainer
    let files: FilmFiles
    private(set) var film: Film
    private(set) var generation: Int
    private(set) var pending: Bool
    private(set) var transfer = TransferState()
    private(set) var revision = 0
    private(set) var hasBeforeSync = false
    private(set) var hasPrevious: Bool
    private(set) var hasScriptHistory = false

    nonisolated static var defaultRoot: URL {
        // An alternate Mac build must never open the personal installation’s store.
        let folder = Bundle.main.bundleIdentifier ?? "com.saketmanolkar.slate"
        return URL.applicationSupportDirectory.appending(path: folder, directoryHint: .isDirectory)
    }

    init(root: URL = LocalStore.defaultRoot) throws {
        let directory = root.appendingPathComponent("Files", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        files = FilmFiles(directory: directory)
        let schema = Schema(versionedSchema: TransferSchema.self)
        let config = ModelConfiguration(schema: schema, url: root.appendingPathComponent("Slate.store"),
                                        cloudKitDatabase: .none)
        container = try ModelContainer(for: schema, migrationPlan: LocalMigration.self, configurations: [config])
        let context = ModelContext(container)
        context.autosaveEnabled = false
        let records = try context.fetch(FetchDescriptor<Record>())
        let record: Record
        if let existing = records.first {
            guard records.count == 1, existing.key == "current" else { throw FilmError.damaged }
            record = existing
        } else {
            // Presence of the row is the marker, even when every scene has been removed.
            record = Record(payload: try FilmPayload.encode(.initial()))
            context.insert(record)
            try context.save()
        }
        film = try FilmPayload.decode(record.payload)
        generation = record.generation
        pending = record.pending
        hasPrevious = record.previous != nil
        revision = record.baseRevision ?? 0
        if let journal = try context.fetch(FetchDescriptor<TransferSchema.Journal>()).first {
            transfer = try JSONDecoder().decode(TransferState.self, from: journal.metadata)
            hasBeforeSync = journal.beforeSync != nil
        }
        hasScriptHistory = try context.fetch(FetchDescriptor<History>()).first?.previous != nil
    }

    func installSeed(from directory: URL) throws {
        guard film.screenplay == nil, !film.scenes.isEmpty,
              try ModelContext(container).fetch(FetchDescriptor<History>()).isEmpty else { return }
        let index = directory.appendingPathComponent("index.json")
        guard FileManager.default.fileExists(atPath: index.path) else { return }
        let seed = try JSONDecoder().decode(DaturaSeed.self, from: Data(contentsOf: index))
        let candidate = try seed.prepare(film, in: directory, files: files)
        try commit(candidate, change: .seed)
    }

    func apply(_ revision: Revision) throws {
        guard revision.generation == generation, revision.original == film else { throw FilmError.stale }
        guard revision.canApply else { throw DraftError.mapping }
        for file in film.files { _ = try files.read(file) }
        let source = try files.store(revision.draft.bytes, kind: .screenplay)
        try commit(revision.applying(file: source), change: .script)
    }

    func undoScript(expectedGeneration: Int) throws {
        guard expectedGeneration == generation else { throw FilmError.stale }
        let context = ModelContext(container)
        guard let previous = try context.fetch(FetchDescriptor<History>()).first?.previous else {
            throw FilmError.damaged
        }
        let candidate = try FilmPayload.decode(previous)
        guard candidate.id == film.id else { throw FilmError.stale }
        for file in candidate.files + film.files { _ = try files.read(file) }
        try commit(candidate, change: .script)
    }

    func save(_ candidate: Film) throws {
        guard candidate != film else { return }
        let known = Set(film.files)
        for file in candidate.files where !known.contains(file) { _ = try files.read(file) }
        try commit(candidate, change: .edit)
    }

    func exportBackup(draft: Film? = nil) throws -> Data {
        let snapshot = draft ?? film
        let payload = try FilmPayload.encode(snapshot)
        var attachments: [String: Data] = [:]
        for file in snapshot.files { attachments[file.sha256] = try files.read(file) }
        return try JSONEncoder().encode(FilmBackup(payload: payload, checksum: payload.digest, attachments: attachments))
    }

    func restore(_ data: Data, expectedGeneration: Int) throws {
        guard generation == expectedGeneration else { throw FilmError.stale }
        let backup = try JSONDecoder().decode(FilmBackup.self, from: data)
        let candidate = try backup.unpack()
        // All bytes are checked first. Interrupted staging can only leave unused files.
        for file in candidate.files {
            guard let bytes = backup.attachments[file.sha256] else { throw FilmError.invalidFile }
            try files.materialize(bytes, as: file)
        }
        try commit(candidate, change: .backup)
    }

    func undoRestore(expectedGeneration: Int) throws {
        guard generation == expectedGeneration else { throw FilmError.stale }
        let context = ModelContext(container)
        guard let previous = try context.fetch(FetchDescriptor<Record>()).first?.previous else {
            throw FilmError.damaged
        }
        let candidate = try FilmPayload.decode(previous)
        for file in candidate.files { _ = try files.read(file) }
        try commit(candidate, change: .backup)
    }

    // Persist the attempt before the publish request. After a lost response the
    // server's snapshot ID proves whether that exact version reached the server.
    func beginUpload(scope: String, id: UUID, digest: String, expected: Int) throws {
        guard generation == expected, transfer.scope == nil || transfer.scope == scope else {
            throw FilmError.stale
        }
        var next = transfer
        next.scope = scope
        next.attempt = .init(id: id, generation: generation, digest: digest)
        try checkpoint(next, base: revision, dirty: pending)
    }

    func acknowledge(scope: String, id: UUID, digest: String, base: Int) throws {
        guard transfer.scope == scope, let attempt = transfer.attempt, attempt.id == id,
              attempt.digest == digest, base > 0, base - 1 == revision else { throw FilmError.stale }
        var next = transfer
        next.accepted = id
        next.attempt = nil
        try checkpoint(next, base: base, dirty: generation != attempt.generation)
    }

    private func transaction() throws -> (ModelContext, Record, TransferSchema.Journal) {
        let context = ModelContext(container)
        context.autosaveEnabled = false
        guard let record = try context.fetch(FetchDescriptor<Record>()).first,
              record.generation == generation, (record.baseRevision ?? 0) == revision else {
            throw FilmError.stale
        }
        let journal: TransferSchema.Journal
        if let stored = try context.fetch(FetchDescriptor<TransferSchema.Journal>()).first {
            guard try JSONDecoder().decode(TransferState.self, from: stored.metadata) == transfer
            else { throw FilmError.stale }
            journal = stored
        } else {
            journal = TransferSchema.Journal(metadata: Data())
            context.insert(journal)
        }
        return (context, record, journal)
    }

    private func checkpoint(_ next: TransferState, base: Int, dirty: Bool) throws {
        let (context, record, journal) = try transaction()
        record.baseRevision = base
        record.pending = dirty
        journal.metadata = try JSONEncoder().encode(next)
        try context.save()
        revision = base
        transfer = next
        pending = dirty
    }

    func installSync(_ candidate: Film, scope: String, base: Int, snapshot: UUID, expected: Int) throws {
        guard generation == expected, base > revision, transfer.scope == nil || transfer.scope == scope
        else { throw FilmError.stale }
        for file in film.files + candidate.files { _ = try files.read(file) }
        try commit(candidate, change: .download(scope, base, snapshot))
    }

    func restoreBeforeSync(expected: Int) throws {
        let context = ModelContext(container)
        guard generation == expected, let previous = try context.fetch(FetchDescriptor<TransferSchema.Journal>()).first?.beforeSync
        else { throw FilmError.stale }
        let candidate = try FilmPayload.decode(previous)
        for file in candidate.files + film.files { _ = try files.read(file) }
        try commit(candidate, change: .backup)
    }

    private enum Change {
        case seed, edit, backup, script
        case download(String, Int, UUID)
    }

    private func commit(_ candidate: Film, change: Change) throws {
        let payload = try FilmPayload.encode(candidate)
        let (context, record, journal) = try transaction()
        var next = transfer
        next.edited = Date()
        record.pending = true
        let existing = try context.fetch(FetchDescriptor<History>()).first
        let history = existing ?? History()
        if case .edit = change { /* Editing alone does not consume the initial seed. */ }
        else if existing == nil { context.insert(history) }
        switch change {
        case .backup:
            record.previous = record.payload
            if candidate.id != film.id { history.previous = nil }
        case .download(let scope, let base, let snapshot):
            journal.beforeSync = record.payload
            if candidate.id != film.id { history.previous = nil }
            next = TransferState(scope: scope, accepted: snapshot)
            record.baseRevision = base
            record.pending = false
        case .script: history.previous = record.payload
        case .seed, .edit: break
        }
        record.payload = payload
        record.generation += 1
        journal.metadata = try JSONEncoder().encode(next)
        try context.save()
        film = candidate
        generation = record.generation
        revision = record.baseRevision ?? 0
        pending = record.pending
        transfer = next
        hasBeforeSync = journal.beforeSync != nil
        hasScriptHistory = history.previous != nil
        hasPrevious = record.previous != nil
    }
}
