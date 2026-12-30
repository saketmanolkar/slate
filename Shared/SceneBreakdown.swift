import SwiftUI

struct SceneBreakdown: View {
    let sceneID: UUID
    @EnvironmentObject private var session: FilmSession
    @State private var expanded: UUID?
    @State private var category: BreakdownCategory?
    @State private var textEdit: ItemDraft?
    @State private var linking: Resource?
    @State private var resource: ResourceDraft?
    @State private var unlink: BreakdownItem?
    @State private var error: String?

    var body: some View {
        if let film = session.film, let scene = session.scenes.first(where: { $0.id == sceneID }) {
            FilmPage(title: "Pre-production") {
                NotesLink(sceneID: sceneID)
                Strip(title: "Scene breakdown", count: scene.categories.count)
                ForEach(scene.categories) { group in
                    let open = expanded == group.id
                    Button {
                        expanded = open ? nil : group.id
                    } label: {
                        FilmRow(title: group.label, detail: open ? "" : preview(group, film),
                                icon: open ? "minus" : "plus")
                    }.buttonStyle(.plain).accessibilityValue(open ? "Expanded" : "Collapsed")
                    if open {
                        contents(group, film).padding(.leading, 16)
                    }
                    Divider()
                }
                FilmAction(title: "Add category") {
                    category = BreakdownCategory(label: "", kind: .plain)
                }.padding(.top, 12)
                if !scene.categories.contains(where: { $0.kind == .props }) {
                    FilmAction(title: "Link prop") { linking = .props }
                }
                if !scene.categories.contains(where: { $0.kind == .locations }) {
                    FilmAction(title: "Link location") { linking = .locations }
                }
            }
            #if os(macOS)
            .buttonStyle(.plain)
            #endif
            .sheet(item: $category) { value in
                CategoryEditor(sceneID: sceneID, category: value,
                               existing: scene.categories.contains { $0.id == value.id })
            }
            .sheet(item: $textEdit) { ItemEditor(sceneID: sceneID, draft: $0) }
            .sheet(item: $resource) { ResourceEditor(draft: $0) }
            .sheet(item: $linking) { kind in LinkResource(kind: kind, sceneID: sceneID) }
            .alert("Remove from scene \(scene.number)?", isPresented: Binding(
                get: { unlink != nil }, set: { if !$0 { unlink = nil } }
            ), presenting: unlink) { item in
                Button("Cancel", role: .cancel) {}
                Button("Unlink", role: .destructive) {
                    do { try session.edit { try $0.setLink(item.value, sceneID: sceneID, linked: false) } }
                    catch { self.error = error.localizedDescription }
                }
            } message: { item in
                Text("\(name(item, film)) will stay in Resources and all other scenes.")
            }
            .editError($error)
        }
    }

    private func preview(_ group: BreakdownCategory, _ film: Film) -> String {
        guard !group.items.isEmpty else { return "None" }
        let text = group.items.map { name($0, film) }.joined(separator: " · ")
        return text.count > 72 ? String(text.prefix(72)) + "…" : text
    }

    private func name(_ item: BreakdownItem, _ film: Film) -> String {
        switch item.value {
        case .text(let text): return text
        case .prop(let id): return film.props.first { $0.id == id }?.name ?? ""
        case .location(let id): return film.locations.first { $0.id == id }?.name ?? ""
        }
    }

    private func contents(_ group: BreakdownCategory, _ film: Film) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(group.items) { item in
                HStack {
                    Button {
                        switch item.value {
                        case .text(let text): textEdit = ItemDraft(category: group, item: item, text: text)
                        case .prop(let id):
                            if let prop = film.props.first(where: { $0.id == id }) {
                                resource = ResourceDraft(film: film, prop: prop)
                            }
                        case .location(let id):
                            if let place = film.locations.first(where: { $0.id == id }) {
                                resource = ResourceDraft(film: film, location: place)
                            }
                        }
                    } label: { FilmRow(title: name(item, film), icon: "pencil") }.buttonStyle(.plain)
                    if group.kind != .plain {
                        Button { unlink = item } label: {
                            Image(systemName: "minus.circle").frame(width: 44, height: 44)
                        }.accessibilityLabel("Unlink \(name(item, film))")
                    }
                }
            }
            if group.kind == .plain {
                let prop = group.label.matchesName("Props")
                let shared = prop || group.label.matchesName("Location")
                if shared {
                    Button { linking = prop ? .props : .locations } label: {
                        FilmRow(title: prop ? "Add or link prop" : "Add or link location", icon: "link")
                    }
                }
                Button { textEdit = ItemDraft(category: group) } label: {
                    FilmRow(title: shared ? "Add note" : "Add item", icon: "plus")
                }
            } else {
                let prop = group.kind == .props
                Button { linking = prop ? .props : .locations } label: {
                    FilmRow(title: prop ? "Link prop" : "Link location", icon: "plus")
                }
            }
            Button { category = group } label: {
                FilmRow(title: "Edit category", icon: "square.and.pencil")
            }
        }
    }
}

private struct CategoryEditor: View {
    let sceneID: UUID
    @State var category: BreakdownCategory
    let existing: Bool
    @EnvironmentObject private var session: FilmSession
    var body: some View {
        EditForm(title: existing ? "Edit category" : "Add category",
                 deletion: "Remove this category and all of its items from the scene? Shared resources stay available.",
                 remove: existing ? delete : nil, save: save) {
            Section("Category") { TextField("Name", text: $category.label) }
        }
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #endif
    }
    private func save() throws {
        try session.edit { try $0.scenes.update(sceneID) { try $0.saveCategory(category) } }
    }
    private func delete() throws {
        try session.edit { try $0.scenes.update(sceneID) { $0.categories.removeAll { $0.id == category.id } } }
    }
}

private struct ItemDraft: Identifiable {
    let id = UUID()
    let category: BreakdownCategory
    var item: BreakdownItem?
    var text = ""
}

private struct ItemEditor: View {
    let sceneID: UUID
    @State var draft: ItemDraft
    @EnvironmentObject private var session: FilmSession
    var body: some View {
        EditForm(title: draft.category.label, deletion: "Remove this item from the scene?",
                 remove: draft.item == nil ? nil : delete, save: save) {
            TextField("Item", text: $draft.text, axis: .vertical).lineLimit(3...12)
        }
    }
    private func save() throws {
        let value = try draft.text.required("an item")
        try change { group in
            group.items.put(BreakdownItem(id: draft.item?.id ?? UUID(), value: .text(value)))
        }
    }
    private func delete() throws { try change { $0.items.removeAll { $0.id == draft.item?.id } } }
    private func change(_ edit: (inout BreakdownCategory) -> Void) throws {
        try session.edit { try $0.scenes.update(sceneID) { try $0.categories.update(draft.category.id, edit) } }
    }
}

private struct LinkResource: View {
    let kind: Resource
    let sceneID: UUID
    @EnvironmentObject private var session: FilmSession
    @Environment(\.dismiss) private var dismiss
    @State private var search = ""
    @State private var newItem: ResourceDraft?
    @State private var error: String?

    var body: some View {
        NavigationStack {
            List {
                Button(kind == .props ? "New prop" : "New location", systemImage: "plus") {
                    newItem = ResourceDraft(kind: kind, links: [sceneID])
                }
                if let film = session.film {
                    if kind == .props {
                        ForEach(film.props) { row in option(row.name, .prop(row.id), film) }
                    } else {
                        ForEach(film.locations) { row in option(row.name, .location(row.id), film) }
                    }
                }
            }
            #if os(macOS)
            .safeAreaInset(edge: .top) {
                TextField("Search", text: $search).textFieldStyle(.roundedBorder).padding(12)
            }
            #else
            .searchable(text: $search)
            #endif
            .navigationTitle(kind == .props ? "Link prop" : "Link location")
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #else
            .frame(minWidth: 420, minHeight: 380)
            #endif
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } } }
            .sheet(item: $newItem) { draft in
                ResourceEditor(draft: draft, onSaved: { dismiss() })
            }
            .editError($error)
        }
    }

    @ViewBuilder private func option(_ name: String, _ value: BreakdownValue, _ film: Film) -> some View {
        if search.isEmpty || name.localizedCaseInsensitiveContains(search) {
            let linked = film.scenes(linkedTo: value).contains { $0.id == sceneID }
            Button {
                do {
                    try session.edit { try $0.setLink(value, sceneID: sceneID, linked: true) }
                    dismiss()
                } catch { self.error = error.localizedDescription }
            } label: { FilmRow(title: name, icon: linked ? "checkmark" : "plus") }.disabled(linked)
        }
    }
}
