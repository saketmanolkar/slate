import SwiftUI

struct MacWorkspace: View {
    @Environment(\.colorScheme) private var scheme
    @State private var section = Workspace.scenes
    @EnvironmentObject private var session: FilmSession
    @State private var selectedID: UUID?
    @State private var resource: Resource? = .screenplay
    @State private var stage = Stage.shoot

    var body: some View {
        let style = SlateStyle(scheme)
        NavigationSplitView {
            VStack(spacing: 0) {
                FilmHeading(size: 44)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 12)
                Picker("Workspace", selection: $section) {
                    ForEach(Workspace.allCases, id: \.self) { Text($0.rawValue) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
                if section == .scenes {
                    List(session.scenes, selection: $selectedID) { entry in
                        SceneLabel(scene: entry, compact: true)
                            .padding(.vertical, 4)
                    }
                } else {
                    List(Resource.allCases, id: \.self, selection: $resource) { item in
                        Label(item.rawValue, systemImage: item.symbol)
                            .padding(.vertical, 6)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(style.panel)
            .navigationSplitViewColumnWidth(min: 220, ideal: 254, max: 340)
            .navigationTitle("Slate")
        } detail: {
            VStack(alignment: .leading, spacing: 24) {
                if section == .scenes, let scene = session.scenes.first(where: { $0.id == selectedID }) {
                    SceneLabel(scene: scene).font(.title)
                    Picker("Scene section", selection: $stage) {
                        ForEach(Stage.allCases, id: \.self) { Text($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    SceneSection(sceneID: scene.id, stage: stage)
                        .id(scene.id)
                } else if section == .resources, let resource {
                    FoundationNotice(title: resource.rawValue, symbol: resource.symbol)
                } else {
                    Text("Select an item in the sidebar.")
                }
            }
            .padding(26)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .background(style.canvas)
        }
        .toolbar { BackupMenu() }
        .onAppear { if selectedID == nil { selectedID = session.scenes.first?.id } }
        .tint(style.ink)
        .frame(minWidth: 790, minHeight: 500)
    }
}
