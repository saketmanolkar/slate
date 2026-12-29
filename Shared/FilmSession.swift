import SwiftUI

// All windows share a single draft. A failed save leaves that draft visible for retry.
@MainActor
final class FilmSession: ObservableObject {
    @Published private(set) var film: Film?
    @Published private(set) var failure: String?
    @Published private(set) var workspaceID = UUID()
    private var store: LocalStore?
    private let root: URL

    init(root: URL = LocalStore.defaultRoot) {
        self.root = root
        open()
    }

    func open() {
        do {
            let local = try LocalStore(root: root)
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

struct SceneSection: View {
    let sceneID: UUID
    let stage: Stage
    @EnvironmentObject private var session: FilmSession
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        if stage == .pre || stage == .post {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text("Edit Notes").font(.title.bold())
                    editor("Pre-production", field: \.preNotes)
                    editor("Post-production", field: \.postNotes)
                }
                #if os(iOS)
                .padding(22)
                #endif
            }
            .background(SlateStyle(scheme).canvas)
        } else {
            FoundationNotice(title: stage.rawValue, symbol: "film", detail: stage.description)
        }
    }

    private func editor(_ title: String, field: WritableKeyPath<FilmScene, String>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title).font(.headline)
            TextEditor(text: session.note(field, sceneID: sceneID))
                .accessibilityLabel(title)
                .font(.body)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 135)
                .padding(10)
                .background(SlateStyle(scheme).panel, in: RoundedRectangle(cornerRadius: 12))
        }
    }
}
