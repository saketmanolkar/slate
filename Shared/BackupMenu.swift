import SwiftUI
import UniformTypeIdentifiers

struct BackupDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let data: Data

    init(data: Data) { self.data = data }

    init(configuration: ReadConfiguration) throws {
        guard let bytes = configuration.file.regularFileContents else { throw FilmError.damaged }
        data = bytes
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

struct BackupMenu: View {
    @EnvironmentObject private var session: FilmSession
    @State private var document: BackupDocument?
    @State private var exporting = false
    @State private var importing = false
    @State private var generation = 0
    @State private var selection: URL?
    @State private var beforeSync = false
    @State private var confirming = false
    @State private var message: String?

    var body: some View {
        Menu {
            Button(session.failure == nil ? "Export Backup…" : "Export Unsaved Draft…", systemImage: "square.and.arrow.up") {
                do {
                    document = BackupDocument(data: try session.backup())
                    exporting = true
                } catch { message = error.localizedDescription }
            }
            Button("Restore Backup…", systemImage: "square.and.arrow.down") {
                generation = session.generation
                importing = true
            }
            .disabled(session.failure != nil)
            if session.store?.hasBeforeSync == true && session.failure == nil {
                Button("Restore Before Sync…", systemImage: "clock.arrow.circlepath") {
                    generation = session.generation
                    beforeSync = true
                }
            }
            if session.hasPrevious && session.failure == nil {
                Button("Restore Previous Copy…", systemImage: "arrow.uturn.backward") {
                    generation = session.generation
                    selection = nil
                    confirming = true
                }
            }
        } label: {
            Label("Backups", systemImage: "ellipsis.circle")
        }
        .fileExporter(isPresented: $exporting, document: document, contentType: .json,
                      defaultFilename: "Slate Backup") { result in
            document = nil
            if case .failure(let error) = result { message = error.localizedDescription }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            do {
                selection = try result.get()
                confirming = true
            } catch { message = error.localizedDescription }
        }
        .alert("Replace the local film?", isPresented: $confirming) {
            Button("Cancel", role: .cancel) {}
            Button("Restore", role: .destructive) { restore() }
        } message: {
            Text("Restore \(selection?.lastPathComponent ?? "the previous copy") on this device? Slate will keep the current film as your one previous copy.")
        }
        .alert("Restore the film from before Sync?", isPresented: $beforeSync) {
            Button("Cancel", role: .cancel) {}
            Button("Restore", role: .destructive) {
                do { try session.restoreBeforeSync(generation: generation) }
                catch { message = error.localizedDescription }
            }
        } message: {
            Text("This replaces this device’s film and keeps the current version under Restore Previous Copy. Your cloud copy stays unchanged.")
        }
        .alert("Backup failed", isPresented: Binding(
            get: { message != nil }, set: { if !$0 { message = nil } }
        )) {
            Button("OK") { message = nil }
        } message: {
            Text(message ?? "")
        }
    }

    private func restore() {
        do {
            let bytes = try selection.map { url in
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                return try Data(contentsOf: url)
            }
            try session.restore(bytes, generation: generation)
        } catch {
            message = error.localizedDescription
        }
    }
}
