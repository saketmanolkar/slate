import PDFKit
import SwiftUI

// All windows share a single draft. A failed save leaves that draft visible for retry.
@MainActor
final class FilmSession: ObservableObject {
    @Published private(set) var film: Film?
    @Published private(set) var failure: String?
    @Published var seedError: String?
    @Published private(set) var workspaceID = UUID()
    private(set) var store: LocalStore?
    private let root: URL

    init(root: URL = LocalStore.defaultRoot) {
        self.root = root
        open()
    }

    func open() {
        do {
            let local = try LocalStore(root: root)
            if root == LocalStore.defaultRoot, let bundle = Bundle.main.resourceURL {
                do { try local.installSeed(from: bundle.appendingPathComponent("Seed/Private")) }
                catch { seedError = error.localizedDescription }
            }
            store = local
            film = local.film
            failure = nil
        } catch {
            failure = error.localizedDescription
        }
    }

    var scenes: [FilmScene] { film?.scenes.filter { !$0.archived } ?? [] }
    var hasPrevious: Bool { store?.hasPrevious == true }
    var generation: Int { store?.generation ?? 0 }

    func note(_ field: WritableKeyPath<FilmScene, String>, sceneID: UUID) -> Binding<String> {
        Binding {
            self.film?.scenes.first { $0.id == sceneID }?[keyPath: field] ?? ""
        } set: { text in
            guard let index = self.film?.scenes.firstIndex(where: { $0.id == sceneID }) else { return }
            self.film?.scenes[index][keyPath: field] = text
            self.save()
        }
    }

    func save() {
        guard let film, let store else { return }
        do {
            try store.save(film)
            failure = nil
        } catch {
            failure = error.localizedDescription
        }
    }

    // A sheet stays open with its draft if validation or persistence fails.
    func edit(_ change: (inout Film) throws -> Void) throws {
        guard let store, var candidate = film, failure == nil else { throw FilmError.stale }
        try change(&candidate)
        try store.save(candidate)
        film = store.film
    }

    func stage(_ bytes: Data, kind: FilmFile.Kind) throws -> FilmFile {
        guard let store, failure == nil else { throw FilmError.stale }
        return try store.files.store(bytes, kind: kind)
    }

    func photo(_ id: UUID, staged: FilmFile? = nil) throws -> Data {
        guard let store, let file = staged ?? film?.files.first(where: { $0.id == id }), file.id == id, file.kind == .photo
        else { throw FilmError.invalidFile }
        return try store.files.read(file)
    }

    var hasScriptHistory: Bool { store?.hasScriptHistory == true }

    func apply(_ revision: Revision) throws {
        guard let store, failure == nil else { throw FilmError.stale }
        try store.apply(revision)
        film = store.film
        workspaceID = UUID()
    }

    func undoScript(generation: Int) throws {
        guard let store, failure == nil else { throw FilmError.stale }
        try store.undoScript(expectedGeneration: generation)
        film = store.film
        workspaceID = UUID()
    }

    func document(_ doc: FilmDocument) throws -> PDFDocument {
        guard let store, let file = film?.files.first(where: { $0.id == doc.fileID }),
              file.kind == .pdf, let pdf = PDFDocument(data: try store.files.read(file)) else {
            throw FilmError.invalidFile
        }
        return pdf
    }

    func refreshTransfer(replaced: Bool) {
        if replaced, failure == nil {
            film = store?.film
            workspaceID = UUID()
        } else {
            objectWillChange.send()
        }
    }

    func restoreBeforeSync(generation: Int) throws {
        guard let store, failure == nil else { throw FilmError.stale }
        try store.restoreBeforeSync(expected: generation)
        refreshTransfer(replaced: true)
    }

    func backup() throws -> Data {
        guard let store, let film else { throw FilmError.damaged }
        return try store.exportBackup(draft: film)
    }

    func restore(_ data: Data?, generation: Int) throws {
        guard let store, failure == nil else { throw FilmError.stale }
        if let data {
            try store.restore(data, expectedGeneration: generation)
        } else {
            try store.undoRestore(expectedGeneration: generation)
        }
        film = store.film
        workspaceID = UUID()
    }
}
