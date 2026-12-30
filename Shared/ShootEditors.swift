import SwiftUI

struct ShotEditor: View {
    let sceneID: UUID
    @State var shot: Shot
    let existing: Bool
    @EnvironmentObject private var session: FilmSession

    var body: some View {
        EditForm(title: existing ? "Edit shot" : "Add shot",
                 deletion: "Remove shot \(shot.number) and all \(shot.takes.count) takes?",
                 remove: existing ? delete : nil, save: save) {
            Section("Shot number") { TextField("Shot number", text: $shot.number).autocorrectionDisabled() }
            Section("Description") {
                TextField("Optional", text: $shot.description, axis: .vertical).lineLimit(2...6)
            }
        }
        #if os(iOS)
        .presentationDetents([.medium, .large])
        #endif
    }

    private func save() throws {
        try session.edit { try $0.scenes.update(sceneID) { try $0.saveShot(shot) } }
    }
    private func delete() throws {
        try session.edit { try $0.scenes.update(sceneID) { try $0.deleteShot(id: shot.id, confirmed: true) } }
    }
}

struct TakeEditor: View {
    let sceneID: UUID
    let shotID: UUID
    @State var take: Take
    let existing: Bool
    @EnvironmentObject private var session: FilmSession
    var body: some View {
        EditForm(title: "Take \(take.number)", action: existing ? "Save" : "Log take",
                 deletion: "Remove take \(take.number) and its notes? Your video file stays untouched.",
                 remove: existing ? delete : nil, save: save) {
            Toggle(isOn: $take.favourite) {
                Label("Favourite", systemImage: take.favourite ? "star.fill" : "star")
            }.tint(SlateStyle.orange)
            Section("Video filename") {
                TextField("Optional", text: $take.filename)
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .autocorrectionDisabled()
            }
            Section("Notes") {
                TextField("Optional", text: $take.notes, axis: .vertical).lineLimit(2...8)
            }
        }
        #if os(iOS)
        .presentationDetents([.fraction(0.65), .large])
        #endif
    }
    private func save() throws {
        try session.edit { try $0.scenes.update(sceneID) { try $0.saveTake(take, shotID: shotID) } }
    }
    private func delete() throws {
        try session.edit { film in
            try film.scenes.update(sceneID) { scene in
                try scene.shots.update(shotID) { $0.takes.removeAll { $0.id == take.id } }
            }
        }
    }
}

struct TakeRow: View {
    let take: Take
    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("Take \(take.number)").fontWeight(.medium)
            if !take.filename.isEmpty { Text(take.filename).font(.subheadline.monospaced()) }
            if !take.notes.isEmpty { Text(take.notes).font(.subheadline).foregroundStyle(.secondary) }
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .padding(.vertical, 8).contentShape(Rectangle())
    }
}

struct FavouriteTakes: View {
    let sceneID: UUID
    @EnvironmentObject private var session: FilmSession
    var body: some View {
        if let scene = session.scenes.first(where: { $0.id == sceneID }) {
            FilmPage(title: "Post-production") {
                NotesLink(sceneID: sceneID)
                Strip(title: "Favourite takes", count: scene.favouriteGroups.reduce(0) { $0 + $1.takes.count })
                if scene.favouriteGroups.isEmpty {
                    Text("Star a take in Production to see it here.").foregroundStyle(.secondary).padding(.top)
                }
                ForEach(scene.favouriteGroups, id: \.shot.id) { group in
                    Text([group.shot.number, group.shot.description].joined(separator: "   "))
                        .font(.headline).padding(.top, 18)
                    ForEach(group.takes) { take in
                        HStack {
                            Image(systemName: "star.fill").foregroundStyle(SlateStyle.orange)
                            TakeRow(take: take)
                        }.textSelection(.enabled)
                        Divider()
                    }
                }
            }
        }
    }
}
