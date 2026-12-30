import SwiftUI

struct MacProduction: View {
    let scene: FilmScene
    @Binding var selection: UUID?
    @EnvironmentObject private var session: FilmSession
    @Environment(\.colorScheme) private var scheme
    @State private var editingShot: Shot?
    @State private var editingTake: Take?
    @State private var confirming = false
    @State private var error: String?

    private var current: Shot? {
        scene.shots.first { $0.id == selection } ?? scene.shots.first
    }

    private var wrapLabel: String { scene.wrapped ? "Reopen scene" : "Wrap scene" }

    var body: some View {
        GeometryReader { bounds in
            if bounds.size.width >= 610 {
                HStack(alignment: .top, spacing: 20) {
                    shots.frame(width: min(330, bounds.size.width * 0.35))
                    Divider()
                    takes
                }
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    compactShots
                    Divider()
                    takes
                }
            }
        }
        .focusedSceneValue(\.shootActions, ShootActions(
            addShot: scene.wrapped ? nil : newShot,
            addTake: scene.wrapped || current == nil ? nil : newTake,
            editShot: current == nil ? nil : { editingShot = current },
            move: move
        ))
        .onChange(of: scene.shots.map(\.id)) { old, ids in
            if let added = ids.first(where: { !old.contains($0) }) { selection = added }
            else if !ids.contains(where: { $0 == selection }) { selection = ids.first }
        }
        .sheet(item: $editingShot) { shot in
            ShotEditor(sceneID: scene.id, shot: shot, existing: scene.shots.contains { $0.id == shot.id })
        }
        .sheet(item: $editingTake) { take in
            if let shot = current {
                TakeEditor(sceneID: scene.id, shotID: shot.id, take: take,
                           existing: shot.takes.contains { $0.id == take.id })
            }
        }
        .alert(wrapLabel + "?", isPresented: $confirming) {
            Button("Cancel", role: .cancel) {}
            Button(wrapLabel) { update { $0.wrapped.toggle() } }
        } message: {
            if scene.wrapped {
                Text("Resume shooting with the existing shots and takes.")
            } else if scene.shots.isEmpty {
                Text("No shots have been logged for this scene.")
            } else if scene.remainingShots.isEmpty {
                Text("All logged shots are complete. You can reopen the scene later.")
            } else {
                Text("Still outstanding — \(scene.remainingShots.map { $0.number + " (" + $0.status.rawValue + ")" }.joined(separator: ", ")). Wrapping keeps their status.")
            }
        }
        .editError($error)
    }

    private var counts: String {
        let total = scene.shots.reduce(0) { $0 + $1.takes.count }
        let reshoots = scene.shots.filter { $0.status == .reshoot }.count
        let open = scene.shots.filter { $0.status == .open }.count
        return "\(total) \(total == 1 ? "take" : "takes") · \(open) open · \(reshoots) for reshoot"
    }

    private var shots: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                caption(scene.wrapped ? "Wrapped" : "Shots")
                Spacer()
                Text(String(format: "%02d", scene.shots.count)).monospacedDigit()
            }
            .frame(height: 26)
            Text(counts).font(.callout).foregroundStyle(.secondary)
            Divider()
            ScrollViewReader { reader in
                ScrollView {
                    VStack(spacing: 4) {
                        ForEach(scene.shots) { shot in
                            shotButton(shot).id(shot.id)
                        }
                    }
                }
                .onChange(of: current?.id, initial: true) { _, id in
                    if let id { reader.scrollTo(id) }
                }
            }
            if !scene.wrapped {
                Button("Add shot", systemImage: "plus", action: newShot)
                    .controlSize(.large).help("Add shot (⌥⌘N)")
            }
            wrapButton
        }
    }

    private func shotButton(_ shot: Shot) -> some View {
        let selected = shot.id == current?.id
        return Button { selection = shot.id } label: {
            VStack(alignment: .leading, spacing: 5) {
                Text(shot.number).font(.callout.monospaced().weight(.medium))
                if !shot.description.isEmpty {
                    Text(shot.description).font(.headline).lineLimit(2)
                }
                Text("\(shot.takes.count) \(shot.takes.count == 1 ? "take" : "takes") · \(shot.status.rawValue.capitalized)")
                    .foregroundStyle(.secondary).font(.callout)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(selected ? SlateStyle(scheme).panel : Color.clear, in: RoundedRectangle(cornerRadius: 10))
            .overlay(alignment: .leading) {
                if selected { Capsule().fill(SlateStyle.orange).frame(width: 3).padding(.vertical, 8) }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
        .contextMenu { Button("Edit shot…") { editingShot = shot } }
    }

    private var compactShots: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                caption(scene.wrapped ? "Wrapped" : "Shots")
                Spacer()
                Text(counts).font(.callout).foregroundStyle(.secondary)
            }
            HStack {
                if let active = current {
                    Picker("Shot", selection: Binding(get: { active.id }, set: { selection = $0 })) {
                        ForEach(scene.shots) { shot in
                            Text("\(shot.number)  \(shot.description) · \(shot.status.rawValue.capitalized)")
                                .lineLimit(1).tag(shot.id)
                        }
                    }.labelsHidden().frame(minWidth: 100, maxWidth: .infinity)
                }
                if !scene.wrapped { Button("Add shot", systemImage: "plus", action: newShot) }
                Spacer(minLength: 0)
                wrapButton
            }
        }
    }

    private var wrapButton: some View {
        Button(wrapLabel, systemImage: scene.wrapped ? "arrow.uturn.backward" : "checkmark.circle") {
            confirming = true
        }
    }

    @ViewBuilder private var takes: some View {
        if let shot = current {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    caption("Shot " + shot.number)
                    Spacer()
                    Button("Edit shot", systemImage: "pencil") { editingShot = shot }
                        .help("Edit shot (⌥⌘E)")
                }.frame(height: 26)
                if !shot.description.isEmpty {
                    Text(shot.description).font(.title2.bold()).lineLimit(2).help(shot.description)
                }
                Picker("Shot status", selection: Binding(get: { shot.status }, set: { value in
                    update { try $0.shots.update(shot.id) { $0.status = value } }
                })) {
                    Text("Open").tag(Shot.Status.open)
                    Text("Complete").tag(Shot.Status.complete)
                    Text("Reshoot").tag(Shot.Status.reshoot)
                }
                .pickerStyle(.segmented)
                .help("Sets the status of shot \(shot.number). All its takes stay visible.")
                Divider()
                ScrollViewReader { reader in
                    ScrollView {
                        VStack(alignment: .leading, spacing: 0) {
                            if shot.takes.isEmpty {
                                Text("No takes logged yet.").foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading).padding(.vertical, 12)
                            }
                            ForEach(shot.takes) { take in
                                takeRow(take, shotID: shot.id).id(take.id)
                                Divider()
                            }
                        }
                    }
                    .id(shot.id)
                    .onChange(of: shot.takes.count) { before, after in
                        if after > before, let last = shot.takes.last { reader.scrollTo(last.id) }
                    }
                }
                if !scene.wrapped {
                    FilmAction(title: "Add take", primary: true, perform: newTake)
                        .help("Log take (⌘Return)")
                }
            }
        } else {
            ContentUnavailableView(scene.wrapped ? "Scene wrapped" : "No shots yet", systemImage: "film",
                description: Text(scene.wrapped ? "Reopen this scene to add shots." : "Add your first shot when you’re ready to shoot."))
        }
    }

    private func takeRow(_ take: Take, shotID: UUID) -> some View {
        HStack(spacing: 12) {
            Button { editingTake = take } label: { TakeRow(take: take) }
                .buttonStyle(.plain).help("Edit take \(take.number)")
            Button {
                update { scene in
                    try scene.shots.update(shotID) { try $0.takes.update(take.id) { $0.favourite.toggle() } }
                }
            } label: {
                Image(systemName: take.favourite ? "star.fill" : "star").font(.title3)
                    .foregroundStyle(take.favourite ? SlateStyle.orange : SlateStyle(scheme).ink)
                    .frame(width: 32, height: 32).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Favourite take \(take.number)").accessibilityValue(take.favourite ? "On" : "Off")
            .help(take.favourite ? "Remove from favourites" : "Add to favourites")
        }
    }

    private func caption(_ title: String) -> some View {
        Text(title.uppercased()).font(.caption.monospaced().weight(.medium)).tracking(1).foregroundStyle(.secondary)
    }

    private func newShot() { editingShot = Shot(number: scene.suggestedShotNumber) }

    private func newTake() {
        if let current { editingTake = Take(number: current.nextTakeNumber) }
    }

    private func move(_ delta: Int) {
        guard let i = scene.shots.firstIndex(where: { $0.id == current?.id }),
              scene.shots.indices.contains(i + delta) else { return }
        selection = scene.shots[i + delta].id
    }

    private func update(_ change: (inout FilmScene) throws -> Void) {
        do { try session.edit { try $0.scenes.update(scene.id, change) } }
        catch { self.error = error.localizedDescription }
    }
}
