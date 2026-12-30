import SwiftUI

struct MacWorkspace: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var session: FilmSession
    @State private var section = Workspace.scenes
    @State private var selectedID: UUID?
    @State private var resource: Resource? = .screenplay
    @State private var stage = Stage.shoot
    @State private var editing: FilmScene?
    @State private var documentRequest: UUID?
    @State private var selectedShot: UUID?

    private var current: FilmScene? {
        session.scenes.first { $0.id == selectedID } ?? session.scenes.first
    }

    var body: some View {
        let style = SlateStyle(scheme)
        NavigationSplitView {
            sidebar
                .scrollContentBackground(.hidden)
                .background(style.panel)
                .navigationSplitViewColumnWidth(min: 224, ideal: 256, max: 320)
                .navigationTitle("Slate")
        } detail: {
            Group {
                if section == .resources {
                    if resource == .screenplay {
                        ScreenplayPage()
                    } else if let resource {
                        ResourceLibrary(resource: resource, documentRequest: $documentRequest).id(resource)
                    }
                } else if let scene = current {
                    VStack(alignment: .leading, spacing: 20) {
                        header(scene)
                        Picker("Scene section", selection: $stage) {
                            ForEach(Stage.allCases, id: \.self) { Text($0.rawValue) }
                        }
                        .pickerStyle(.segmented).controlSize(.large).labelsHidden()
                        detail(scene).id(scene.id).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    }
                } else {
                    ContentUnavailableView {
                        Label("No scenes", systemImage: "film")
                    } actions: {
                        Button("Add scene", action: newScene)
                    }
                }
            }
            .padding(.horizontal, 26).padding(.vertical, 20)
            .frame(minWidth: 480, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(style.canvas)
        }
        .toolbar { CloudControls(); BackupMenu() }
        .sheet(item: $editing) { scene in
            SceneEditor(scene: scene) { id in
                selectedID = id
                section = .scenes
            }
        }
        .onChange(of: session.scenes.map(\.id), initial: true) { _, ids in
            if !ids.contains(where: { $0 == selectedID }) { selectedID = ids.first }
        }
        .onChange(of: selectedID) { _, _ in selectedShot = nil }
        .focusedSceneValue(\.filmActions, FilmActions(
            show: { section = $0 }, stage: { section = .scenes; stage = $0 },
            move: move, addScene: newScene, addPDF: newPDF,
            editScene: current == nil ? nil : { editing = current }
        ))
        .frame(minWidth: 810, minHeight: 530)
    }

    private var sidebar: some View {
        VStack(spacing: 0) {
            FilmHeading(size: 48).padding(.horizontal, 18).padding(.vertical, 12)
            Picker("Workspace", selection: $section) {
                ForEach(Workspace.allCases, id: \.self) { Text($0.rawValue) }
            }
            .pickerStyle(.segmented).labelsHidden().padding(.horizontal, 14)
            HStack {
                Text(section.rawValue.uppercased()).tracking(1)
                Spacer()
                Text(String(format: "%02d", section == .scenes ? session.scenes.count : Resource.allCases.count))
            }
            .font(.caption.monospaced()).foregroundStyle(.secondary)
            .padding(.horizontal, 18).padding(.top, 18).padding(.bottom, 6)
            if section == .scenes {
                ScrollViewReader { reader in
                    List(session.scenes, selection: $selectedID) { scene in
                        SceneLabel(scene: scene, compact: true)
                            .padding(.vertical, 5)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                            .id(scene.id)
                            .contextMenu {
                                Button("Edit scene…") { editing = scene }
                            }
                    }
                    .onChange(of: selectedID, initial: true) { _, id in
                        if let id { reader.scrollTo(id) }
                    }
                }
            } else {
                List(Resource.allCases, selection: $resource) { item in
                    Label(item.rawValue, systemImage: item.symbol)
                        .fontWeight(.medium).padding(.vertical, 8)
                }
            }
            Divider()
            Button(action: section == .scenes ? newScene : newPDF) {
                Label(section == .scenes ? "Add scene" : "Add document", systemImage: "plus")
                    .fontWeight(.medium)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 18).padding(.vertical, 14).contentShape(Rectangle())
            }.buttonStyle(.plain)
        }
    }

    private func header(_ scene: FilmScene) -> some View {
        HStack(spacing: 18) {
            Text(scene.number).font(.system(size: 56, weight: .light)).tracking(-3)
                .monospacedDigit().lineLimit(1).minimumScaleFactor(0.6)
            VStack(alignment: .leading, spacing: 4) {
                Text(scene.name).font(.system(size: 30, weight: .bold)).tracking(-1)
                    .lineLimit(2).minimumScaleFactor(0.7)
                Text(scene.setting).font(.callout.monospaced()).foregroundStyle(.secondary).lineLimit(2)
            }
            Spacer()
            Button("Edit scene", systemImage: "pencil") { editing = scene }
                .labelStyle(.iconOnly).controlSize(.large).help("Edit scene (⌘E)")
        }
    }

    @ViewBuilder private func detail(_ scene: FilmScene) -> some View {
        switch stage {
        case .script: LinkedScript(sceneID: scene.id)
        case .pre: SceneBreakdown(sceneID: scene.id)
        case .shoot: MacProduction(scene: scene, selection: $selectedShot)
        case .post: FavouriteTakes(sceneID: scene.id)
        }
    }

    private func move(_ offset: Int) {
        section = .scenes
        let rows = session.scenes
        guard let i = rows.firstIndex(where: { $0.id == selectedID }), rows.indices.contains(i + offset) else { return }
        selectedID = rows[i + offset].id
    }

    private func newScene() {
        editing = FilmScene(number: session.film?.nextSceneNumber ?? "01", name: "", setting: "")
    }

    private func newPDF() {
        resource = .documents
        section = .resources
        documentRequest = UUID()
    }
}
