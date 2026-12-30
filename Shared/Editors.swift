import SwiftUI

struct EditForm<Fields: View>: View {
    let title: String
    var action = "Save"
    var disabled = false
    var deletion: String?
    var remove: (() throws -> Void)?
    let save: () throws -> Void
    @ViewBuilder let fields: () -> Fields
    @State private var confirming = false
    @State private var error: String?
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        NavigationStack {
            Form {
                fields()
                if remove != nil {
                    Section {
                        Button("Delete", role: .destructive) { confirming = true }
                    }
                }
            }
            #if os(macOS)
            .formStyle(.grouped)
            .safeAreaInset(edge: .top) {
                Text(title).font(.title2.bold()).frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20).padding(.top, 16)
            }
            .safeAreaInset(edge: .bottom) {
                HStack {
                    Spacer()
                    Button("Cancel") { dismiss() }.keyboardShortcut(.cancelAction)
                    Button(action) { perform(save) }.keyboardShortcut(.defaultAction).disabled(disabled)
                }.padding(16).background(.bar)
            }
            .frame(minWidth: 420, idealWidth: 480, minHeight: 350, idealHeight: 480)
            #else
            .scrollContentBackground(.hidden)
            .background(SlateStyle(scheme).canvas)
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
            }
            .safeAreaInset(edge: .bottom) {
                FilmAction(title: action, icon: "checkmark", primary: true) { perform(save) }
                    .disabled(disabled).opacity(disabled ? 0.5 : 1)
                    .padding(.horizontal, 20).padding(.bottom, 6)
                    .background(SlateStyle(scheme).canvas)
            }
            #endif
            .alert("Delete this item?", isPresented: $confirming) {
                Button("Cancel", role: .cancel) {}
                Button("Delete", role: .destructive) { if let remove { perform(remove) } }
            } message: { Text(deletion ?? "This removes the item from the film.") }
            .editError($error)
        }
    }

    private func perform(_ operation: () throws -> Void) {
        do { try operation(); dismiss() }
        catch { self.error = error.localizedDescription }
    }
}

extension View {
    func editError(_ message: Binding<String?>) -> some View {
        alert("Couldn’t save changes", isPresented: Binding(
            get: { message.wrappedValue != nil }, set: { if !$0 { message.wrappedValue = nil } }
        )) {
            Button("OK") { message.wrappedValue = nil }
        } message: { Text(message.wrappedValue ?? "") }
    }
}

struct FilmPage<Content: View>: View {
    let title: String
    @ViewBuilder let content: () -> Content
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(title).font(.largeTitle.bold()).tracking(-1.2).padding(.bottom, 20)
                content()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            #if os(iOS)
            .padding(.horizontal, 22).padding(.vertical, 16)
            #else
            .padding(.bottom, 20)
            #endif
        }
        #if os(iOS)
        .scrollDismissesKeyboard(.interactively)
        .background(SlateStyle(scheme).canvas)
        .navigationBarTitleDisplayMode(.inline)
        #endif
    }
}

struct FilmRow: View {
    let title: String
    var detail = ""
    var icon = "chevron.right"
    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(title).font(.body.weight(.medium))
                if !detail.isEmpty { Text(detail).font(.subheadline).foregroundStyle(.secondary) }
            }
            Spacer(minLength: 0)
            if !icon.isEmpty { Image(systemName: icon).font(.callout).foregroundStyle(.secondary) }
        }
        .multilineTextAlignment(.leading).frame(minHeight: 44)
        .padding(.vertical, 6).contentShape(Rectangle())
    }
}

struct Strip: View {
    let title: String
    var count: Int?
    var body: some View {
        HStack {
            Text(title.uppercased()).tracking(1)
            Spacer()
            if let count { Text(String(format: "%02d", count)) }
        }
        .font(.caption.monospaced().weight(.medium)).foregroundStyle(.secondary)
        .padding(.top, 22).padding(.bottom, 10)
        Divider()
    }
}

struct FilmAction: View {
    let title: String
    var icon = "plus"
    var primary = false
    let perform: () -> Void
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        let style = SlateStyle(scheme)
        Button(action: perform) {
            Label(title, systemImage: icon).font(.body.weight(.semibold))
                #if os(macOS)
                .frame(minHeight: 32).padding(.horizontal, 16)
                #else
                .frame(maxWidth: .infinity, minHeight: 50).padding(.horizontal, 8)
                #endif
                .foregroundStyle(primary ? style.canvas : style.ink)
                .background(primary ? style.ink : style.panel, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .padding(.vertical, 6)
    }
}

struct SceneEditor: View {
    @State var scene: FilmScene
    var onSaved: ((UUID) -> Void)?
    @EnvironmentObject private var session: FilmSession
    var body: some View {
        let existing = session.scenes.contains { $0.id == scene.id }
        EditForm(title: existing ? "Edit scene" : "Add scene",
                 deletion: "Scene \(scene.number) and its notes, breakdown, shots and takes will be removed. The screenplay and shared resources stay in the film.",
                 remove: existing ? delete : nil, save: save) {
            Section("Scene number") { TextField("Number", text: $scene.number) }
            Section("Name") { TextField("Name", text: $scene.name) }
            Section("Setting") { TextField("Setting", text: $scene.setting, axis: .vertical) }
        }
    }
    private func save() throws {
        try session.edit { try $0.saveScene(scene) }
        onSaved?(scene.id)
    }
    private func delete() throws { try session.edit { $0.scenes.removeAll { $0.id == scene.id } } }
}

struct EditNotes: View {
    let sceneID: UUID
    @EnvironmentObject private var session: FilmSession
    @Environment(\.colorScheme) private var scheme
    @FocusState private var typing: Bool

    var body: some View {
        FilmPage(title: "Edit Notes") {
            field("Pre-production", \.preNotes)
            field("Post-production", \.postNotes)
        }
        #if os(iOS)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { typing = false }
            }
        }
        #endif
    }

    private func field(_ name: String, _ field: WritableKeyPath<FilmScene, String>) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(name).font(.headline)
            TextEditor(text: session.note(field, sceneID: sceneID))
                .focused($typing).accessibilityLabel(name)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 155).padding(10)
                .background(SlateStyle(scheme).panel, in: RoundedRectangle(cornerRadius: 12))
        }.padding(.bottom, 24)
    }
}

struct NotesLink: View {
    let sceneID: UUID
    @State private var showing = false
    var body: some View {
        #if os(macOS)
        Button("Edit Notes", systemImage: "square.and.pencil") { showing = true }
            .controlSize(.large)
            .keyboardShortcut("e", modifiers: [.command, .shift])
            .sheet(isPresented: $showing) {
                VStack(alignment: .trailing) {
                    EditNotes(sceneID: sceneID)
                    Button("Done") { showing = false }.keyboardShortcut(.cancelAction)
                }
                .padding(24).frame(minWidth: 490, idealWidth: 610, minHeight: 450, idealHeight: 580)
            }
        #else
        NavigationLink { EditNotes(sceneID: sceneID) } label: {
            FilmRow(title: "Edit Notes", icon: "square.and.pencil")
        }.buttonStyle(.plain)
        #endif
    }
}
