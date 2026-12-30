import SwiftUI
import PDFKit
import PhotosUI

struct ResourceDraft: Identifiable {
    let id = UUID()
    let kind: Resource
    var links: Set<UUID>
    var original: BreakdownValue?
    var prop = Prop(name: "")
    var quantity = ""
    var location = Location(name: "")
    var cast = CastingEntry(character: "")
    var existing = false

    init(kind: Resource, links: Set<UUID> = []) {
        self.kind = kind
        self.links = links
    }

    init(film: Film, prop: Prop) {
        self.init(kind: .props, links: Set(film.scenes(linkedTo: .prop(prop.id)).map(\.id)))
        self.prop = prop
        quantity = prop.quantity.map(String.init) ?? ""
        original = .prop(prop.id)
        existing = true
    }

    init(film: Film, location: Location) {
        self.init(kind: .locations, links: Set(film.scenes(linkedTo: .location(location.id)).map(\.id)))
        self.location = location
        original = .location(location.id)
        existing = true
    }

    init(cast: CastingEntry) {
        self.init(kind: .casting)
        self.cast = cast
        existing = true
    }
}

struct ResourceLibrary: View {
    let resource: Resource
    @Binding var documentRequest: UUID?

    init(resource: Resource, documentRequest: Binding<UUID?> = .constant(nil)) {
        self.resource = resource
        _documentRequest = documentRequest
    }

    @EnvironmentObject private var session: FilmSession
    @State private var editing: ResourceDraft?
    @State private var reading: FilmDocument?
    @State private var renaming: FilmDocument?
    @State private var importing = false
    @State private var error: String?
    @State private var search = ""

    var body: some View {
        FilmPage(title: resource.rawValue) {
            if let film = session.film {
                if resource != .documents {
                    HStack {
                        Image(systemName: "magnifyingglass")
                        TextField("Search", text: $search).autocorrectionDisabled()
                        if !search.isEmpty {
                            Button("Clear", systemImage: "xmark.circle.fill") { search = "" }
                                .labelStyle(.iconOnly)
                        }
                    }.frame(minHeight: 44)
                }
                Divider()
                rows(film)
            }
        }
        .task(id: documentRequest) {
            if resource == .documents, documentRequest != nil {
                documentRequest = nil
                importing = true
            }
        }
        .sheet(item: $editing) { ResourceEditor(draft: $0) }
        .sheet(item: $renaming) { DocumentEditor(document: $0) }
        .sheet(item: $reading) { item in
            NavigationStack {
                Group {
                    if let pdf = try? session.document(item) { PDFReader(document: pdf) }
                    else { ContentUnavailableView("Couldn’t open this PDF", systemImage: "doc") }
                }
                .navigationTitle(item.name)
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #else
                .frame(minWidth: 520, idealWidth: 700, minHeight: 450, idealHeight: 690)
                #endif
                .toolbar { Button("Done") { reading = nil } }
            }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.pdf]) { result in
            do {
                let url = try result.get()
                let access = url.startAccessingSecurityScopedResource()
                defer { if access { url.stopAccessingSecurityScopedResource() } }
                let data = try Data(contentsOf: url)
                guard let pdf = PDFDocument(data: data), !pdf.isLocked, pdf.pageCount > 0 else {
                    throw EditError("Choose a readable, unlocked PDF.")
                }
                let file = try session.stage(data, kind: .pdf)
                try session.edit { film in
                    film.files.append(file)
                    film.documents.append(FilmDocument(name: url.lastPathComponent, fileID: file.id))
                }
            } catch { self.error = error.localizedDescription }
        }
        .editError($error)
    }

    private func matches(_ text: String) -> Bool { search.isEmpty || text.localizedCaseInsensitiveContains(search) }

    private func linked(_ film: Film, _ value: BreakdownValue, _ status: String) -> String {
        let numbers = film.scenes(linkedTo: value).map { $0.number + ($0.archived ? " (archived)" : "") }
        return status.capitalized + (numbers.isEmpty ? "" : "  ·  " + numbers.joined(separator: ", "))
    }

    @ViewBuilder private func rows(_ film: Film) -> some View {
        switch resource {
        case .documents:
            ForEach(film.documents) { item in
                HStack {
                    Button { reading = item } label: { FilmRow(title: item.name, icon: "doc") }
                        .buttonStyle(.plain)
                    Button { renaming = item } label: {
                        Image(systemName: "ellipsis").frame(width: 44, height: 44).contentShape(Rectangle())
                    }.accessibilityLabel("Edit " + item.name)
                }
                Divider()
            }
            FilmAction(title: "Add document") { importing = true }
        case .props:
            ForEach(film.props.filter { matches($0.name) }) { item in
                Button { editing = ResourceDraft(film: film, prop: item) } label: {
                    FilmRow(title: item.name, detail: linked(film, .prop(item.id), item.status.rawValue))
                }.buttonStyle(.plain)
                Divider()
            }
            FilmAction(title: "Add prop") { editing = ResourceDraft(kind: .props) }
        case .locations:
            ForEach(film.locations.filter { matches($0.name + " " + $0.address) }) { item in
                Button { editing = ResourceDraft(film: film, location: item) } label: {
                    FilmRow(title: item.name, detail: linked(film, .location(item.id), item.status.rawValue))
                }.buttonStyle(.plain)
                Divider()
            }
            FilmAction(title: "Add location") { editing = ResourceDraft(kind: .locations) }
        case .casting:
            ForEach(film.casting.filter { matches($0.character + " " + $0.person) }) { item in
                Button { editing = ResourceDraft(cast: item) } label: {
                    FilmRow(title: item.character, detail: [item.requirement, item.person].filter { !$0.isEmpty }.joined(separator: " · "))
                }.buttonStyle(.plain)
                Divider()
            }
            FilmAction(title: "Add entry") { editing = ResourceDraft(kind: .casting) }
        case .screenplay: EmptyView()
        }
    }
}

private struct DocumentEditor: View {
    @State var document: FilmDocument
    @EnvironmentObject private var session: FilmSession
    var body: some View {
        EditForm(title: "Edit document", deletion: "Remove this PDF from Slate? The original stays unchanged.",
                 remove: delete, save: save) {
            Section("Document name") { TextField("Name", text: $document.name) }
        }
    }
    private func save() throws {
        try session.edit { film in
            try film.documents.update(document.id) { $0.name = try document.name.required("a document name") }
        }
    }
    private func delete() throws {
        try session.edit { film in
            film.documents.removeAll { $0.id == document.id }
            film.discardUnusedReferences()
        }
    }
}

struct ResourceEditor: View {
    @State var draft: ResourceDraft
    var onSaved: (() -> Void)?
    @EnvironmentObject private var session: FilmSession
    #if os(macOS)
    @State private var choosingPhotos = false
    #else
    @State private var selection: [PhotosPickerItem] = []
    #endif
    @State private var pending: [FilmFile] = []
    @State private var loading = false
    @State private var error: String?

    private var deletion: String {
        guard let value = draft.original, let film = session.film else { return "Delete this entry?" }
        let affected = film.scenes(linkedTo: value).map(\.number).joined(separator: ", ")
        return affected.isEmpty ? "Delete from Resources?" : "Delete from Resources and unlink from scenes \(affected)?"
    }

    var body: some View {
        EditForm(title: draft.kind.rawValue, disabled: loading, deletion: deletion,
                 remove: draft.existing ? delete : nil, save: save) {
            switch draft.kind {
            case .props: propFields
            case .locations: locationFields
            case .casting:
                Section("Character") { TextField("Character", text: $draft.cast.character) }
                Section("Requirement") { TextField("Requirement", text: $draft.cast.requirement, axis: .vertical) }
                Section("Person") { TextField("Unassigned", text: $draft.cast.person) }
            default: EmptyView()
            }
            if draft.kind == .locations || draft.kind == .props {
                Section("Linked scenes") {
                    ForEach(session.scenes) { scene in
                        Toggle("\(scene.number)   \(scene.name)", isOn: Binding(
                            get: { draft.links.contains(scene.id) },
                            set: { if $0 { draft.links.insert(scene.id) } else { draft.links.remove(scene.id) } }
                        ))
                    }
                }
            }
        }
        #if os(macOS)
        .fileImporter(isPresented: $choosingPhotos, allowedContentTypes: [.image], allowsMultipleSelection: true) { result in
            do {
                for url in try result.get() {
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let bytes = try Data(contentsOf: url)
                    guard NSImage(data: bytes) != nil else { throw EditError("Choose a readable image.") }
                    let file = try session.stage(bytes, kind: .photo)
                    pending.append(file)
                    draft.location.photoIDs.append(file.id)
                }
            } catch { self.error = error.localizedDescription }
        }
        #else
        .onChange(of: selection) { _, items in
            guard !items.isEmpty else { return }
            loading = true
            Task {
                defer { selection = []; loading = false }
                do {
                    for item in items {
                        guard let bytes = try await item.loadTransferable(type: Data.self),
                              UIImage(data: bytes) != nil else { throw EditError("Couldn’t load the selected photo.") }
                        let file = try session.stage(bytes, kind: .photo)
                        pending.append(file)
                        draft.location.photoIDs.append(file.id)
                    }
                } catch { self.error = error.localizedDescription }
            }
        }
        #endif
        .editError($error)
    }

    @ViewBuilder private var propFields: some View {
        Section("Name") { TextField("Name", text: $draft.prop.name, axis: .vertical) }
        Section("Quantity") { TextField("Unknown", text: $draft.quantity)
            #if os(iOS)
            .keyboardType(.numberPad)
            #endif
        }
        Picker("Status", selection: $draft.prop.status) {
            Text("Pending").tag(Prop.Status.pending)
            Text("Arranged").tag(Prop.Status.arranged)
            Text("Acquired").tag(Prop.Status.acquired)
        }
        Section("Notes") { TextField("Notes", text: $draft.prop.notes, axis: .vertical) }
    }

    @ViewBuilder private var locationFields: some View {
        Section("Location name") { TextField("Name", text: $draft.location.name, axis: .vertical) }
        Section("Actual location") { TextField("Street or address", text: $draft.location.address, axis: .vertical) }
        Section("Map link") {
            TextField("https://", text: $draft.location.mapLink)
                #if os(iOS)
                .keyboardType(.URL).textInputAutocapitalization(.never)
                #endif
                .autocorrectionDisabled()
            if let url = URL(string: draft.location.mapLink), ["https","http"].contains(url.scheme?.lowercased() ?? "") {
                Link("Open map", destination: url)
            }
        }
        Picker("Status", selection: $draft.location.status) {
            Text("Pending").tag(Location.Status.pending)
            Text("Shortlisted").tag(Location.Status.shortlisted)
            Text("Confirmed").tag(Location.Status.confirmed)
        }
        Section("Notes") { TextField("Notes", text: $draft.location.notes, axis: .vertical) }
        Section("Reference photos") {
            ForEach(draft.location.photoIDs, id: \.self) { id in
                ReferencePhoto(id: id, file: pending.first { $0.id == id }) {
                    draft.location.photoIDs.removeAll { $0 == id }
                }
            }
            #if os(macOS)
            Button("Add photos…", systemImage: "photo.badge.plus") { choosingPhotos = true }
            #else
            if loading { ProgressView() }
            PhotosPicker(selection: $selection, matching: .images) {
                Label("Add photos", systemImage: "photo.badge.plus")
            }.disabled(loading)
            #endif
        }
    }

    private func save() throws {
        try session.edit { film in
            switch draft.kind {
            case .props:
                let quantity = draft.quantity.trimmed
                var prop = draft.prop
                prop.quantity = Int(quantity)
                if !quantity.isEmpty && prop.quantity == nil { throw EditError("Enter a whole number or leave quantity blank.") }
                try film.saveProp(prop, links: draft.links)
            case .locations:
                film.files.append(contentsOf: pending.filter { draft.location.photoIDs.contains($0.id) })
                try film.saveLocation(draft.location, links: draft.links)
            case .casting:
                var entry = draft.cast
                entry.character = try entry.character.required("a character")
                film.casting.put(entry)
            default: throw FilmError.invalidLink
            }
        }
        onSaved?()
    }

    private func delete() throws {
        try session.edit { film in
            if let resource = draft.original {
                try film.deleteResource(resource, confirmed: true)
                film.discardUnusedReferences()
            } else {
                film.casting.removeAll { $0.id == draft.cast.id }
            }
        }
    }
}

private struct ReferencePhoto: View {
    let id: UUID
    let file: FilmFile?
    let remove: () -> Void
    @EnvironmentObject private var session: FilmSession
    @State private var image: Image?
    @State private var confirming = false
    var body: some View {
        VStack {
            if let image {
                image.resizable().scaledToFit().accessibilityLabel("Location reference")
            } else { Text("Photo unavailable") }
            Button("Remove photo", role: .destructive) { confirming = true }
        }
        .task(id: id) {
            if let data = try? session.photo(id, staged: file) {
                #if os(macOS)
                if let preview = NSImage(data: data) { image = Image(nsImage: preview) }
                #else
                if let preview = await UIImage(data: data)?.byPreparingThumbnail(ofSize: CGSize(width: 900, height: 900)) {
                    image = Image(uiImage: preview)
                }
                #endif
            }
        }
        .alert("Remove this reference photo?", isPresented: $confirming) {
            Button("Cancel", role: .cancel) {}
            Button("Remove", role: .destructive) { remove() }
        }
    }
}
