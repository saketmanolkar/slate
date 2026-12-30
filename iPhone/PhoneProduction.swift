import SwiftUI

struct PhoneProduction: View {
    let sceneID: UUID
    @EnvironmentObject private var session: FilmSession
    @State private var editing: Shot?
    @State private var wrapping = false
    @State private var error: String?

    var body: some View {
        if let scene = session.scenes.first(where: { $0.id == sceneID }) {
            let remaining = scene.remainingShots
            let action = scene.wrapped ? "Reopen scene" : "Wrap scene"
            let reshoots = remaining.filter { $0.status == .reshoot }.count
            FilmPage(title: "Production") {
                Text("\(scene.shots.reduce(0) { $0 + $1.takes.count }) takes  ·  \(remaining.count - reshoots) open  ·  \(reshoots) for reshoot")
                    .font(.subheadline.monospacedDigit()).foregroundStyle(.secondary)
                Strip(title: scene.wrapped ? "Wrapped" : "Shots", count: scene.shots.count)
                ForEach(scene.shots) { shot in
                    NavigationLink {
                        ShotDetail(sceneID: scene.id, shotID: shot.id)
                    } label: {
                        HStack(spacing: 14) {
                            Image(systemName: shot.status == .complete ? "checkmark.circle.fill" :
                                    shot.status == .reshoot ? "arrow.clockwise.circle" : "circle")
                                .foregroundStyle(shot.status == .reshoot ? SlateStyle.orange : Color.primary)
                                .accessibilityHidden(true)
                            FilmRow(title: shot.number + (shot.description.isEmpty ? "" : "   " + shot.description),
                                    detail: "\(shot.takes.count) \(shot.takes.count == 1 ? "take" : "takes") · \(shot.status.rawValue.capitalized)")
                        }.contentShape(Rectangle())
                    }.buttonStyle(.plain)
                    Divider()
                }
                if !scene.wrapped {
                    FilmAction(title: "Add shot", primary: true) {
                        editing = Shot(number: scene.suggestedShotNumber)
                    }.padding(.top, 14)
                }
                FilmAction(title: action, icon: scene.wrapped ? "arrow.uturn.backward" : "checkmark",
                           primary: scene.wrapped) { wrapping = true }
            }
            .sheet(item: $editing) { ShotEditor(sceneID: sceneID, shot: $0, existing: false) }
            .alert(action + "?", isPresented: $wrapping) {
                Button("Cancel", role: .cancel) {}
                Button(action) {
                    do { try session.edit { try $0.scenes.update(sceneID) { $0.wrapped.toggle() } } }
                    catch { self.error = error.localizedDescription }
                }
            } message: {
                if scene.wrapped {
                    Text("You can add shots and takes again. All existing work stays in place.")
                } else if scene.shots.isEmpty {
                    Text("No shots logged. You can reopen this scene later.")
                } else if remaining.isEmpty {
                    Text("All logged shots are complete. You can reopen this scene later.")
                } else {
                    Text("Still open or flagged for reshoot — \(remaining.map(\.number).joined(separator: ", ")). Wrapping keeps their status.")
                }
            }
            .editError($error)
        }
    }
}

private struct ShotDetail: View {
    let sceneID: UUID
    let shotID: UUID
    @EnvironmentObject private var session: FilmSession
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme
    @State private var editing: Shot?
    @State private var take: Take?
    @State private var error: String?

    var body: some View {
        if let scene = session.scenes.first(where: { $0.id == sceneID }),
           let shot = scene.shots.first(where: { $0.id == shotID }) {
            FilmPage(title: "Shot " + shot.number) {
                if !shot.description.isEmpty { Text(shot.description).padding(.bottom, 12) }
                Picker("Shot status", selection: Binding(get: { shot.status }, set: { newStatus in
                    change { $0.status = newStatus }
                })) {
                    Text("Open").tag(Shot.Status.open)
                    Text("Complete").tag(Shot.Status.complete)
                    Text("Reshoot").tag(Shot.Status.reshoot)
                }.pickerStyle(.segmented)
                Strip(title: "Takes", count: shot.takes.count)
                ForEach(shot.takes) { entry in
                    HStack(spacing: 8) {
                        Button { take = entry } label: {
                            TakeRow(take: entry)
                        }.buttonStyle(.plain)
                        Button {
                            change { try $0.takes.update(entry.id) { $0.favourite.toggle() } }
                        } label: {
                            Image(systemName: entry.favourite ? "star.fill" : "star")
                                .font(.title3)
                                .foregroundStyle(entry.favourite ? SlateStyle.orange : SlateStyle(scheme).ink)
                                .frame(width: 48, height: 48).contentShape(Rectangle())
                        }
                        .accessibilityLabel("Favourite take \(entry.number)")
                        .accessibilityValue(entry.favourite ? "On" : "Off")
                    }
                    Divider()
                }
            }
            .navigationTitle("Scene \(scene.number)")
            .toolbar {
                Button("Edit shot", systemImage: "pencil") { editing = shot }
            }
            .safeAreaInset(edge: .bottom) {
                Group {
                    if scene.wrapped {
                        FilmAction(title: "Reopen scene", icon: "arrow.uturn.backward") {
                            do { try session.edit { try $0.scenes.update(sceneID) { $0.wrapped = false } } }
                            catch { self.error = error.localizedDescription }
                        }
                    } else {
                        FilmAction(title: "Add take", primary: true) { take = Take(number: shot.nextTakeNumber) }
                    }
                }
                .padding(.horizontal, 22).padding(.bottom, 8).background(SlateStyle(scheme).canvas)
            }
            .sheet(item: $editing) { ShotEditor(sceneID: sceneID, shot: $0, existing: true) }
            .sheet(item: $take) { entry in
                TakeEditor(sceneID: sceneID, shotID: shotID, take: entry,
                           existing: shot.takes.contains { $0.id == entry.id })
            }
            .editError($error)
        } else {
            Color.clear.onAppear { dismiss() }
        }
    }

    private func change(_ operation: (inout Shot) throws -> Void) {
        do { try session.edit { try $0.scenes.update(sceneID) { try $0.shots.update(shotID, operation) } } }
        catch { self.error = error.localizedDescription }
    }
}
