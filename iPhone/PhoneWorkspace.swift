import SwiftUI

struct PhoneWorkspace: View {
    @Environment(\.colorScheme) private var scheme
    @EnvironmentObject private var session: FilmSession
    @State private var openScene: UUID?
    @State private var section = Workspace.scenes

    var body: some View {
        let style = SlateStyle(scheme)
        TabView(selection: $section) {
            NavigationStack {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        FilmHeading(size: 74).padding(.vertical, 20)
                        ForEach(session.scenes) { scene in
                            Divider()
                            sceneRow(scene)
                        }
                    }
                    .padding(.horizontal, 22)
                }
                .background(style.canvas)
                .navigationTitle("Slate")
                .toolbar { BackupMenu() }
                .navigationBarTitleDisplayMode(.inline)
            }
            .tabItem { Label("Scenes", systemImage: "list.bullet") }
            .tag(Workspace.scenes)

            NavigationStack {
                List(Resource.allCases, id: \.self) { item in
                    NavigationLink {
                        FoundationNotice(title: item.rawValue, symbol: item.symbol)
                    } label: {
                        Label(item.rawValue, systemImage: item.symbol)
                    }
                    .listRowBackground(style.panel)
                }
                .scrollContentBackground(.hidden)
                .background(style.canvas)
                .navigationTitle("Resources")
                .toolbar { BackupMenu() }
            }
            .tabItem { Label("Resources", systemImage: "folder") }
            .tag(Workspace.resources)
        }
        .tint(style.ink)
    }

    @ViewBuilder
    private func sceneRow(_ scene: FilmScene) -> some View {
        let expanded = openScene == scene.id
        Button {
            openScene = expanded ? nil : scene.id
        } label: {
            HStack {
                SceneLabel(scene: scene)
                Spacer()
                Image(systemName: expanded ? "minus" : "plus")
            }
            .frame(minHeight: 76)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(expanded ? "Expanded" : "Collapsed")
        if expanded {
            ForEach(Stage.allCases, id: \.self) { stage in
                NavigationLink {
                    SceneSection(sceneID: scene.id, stage: stage)
                        .navigationTitle(scene.name)
                        .navigationBarTitleDisplayMode(.inline)
                } label: {
                    HStack {
                        Text(stage.rawValue)
                        Spacer()
                        Image(systemName: "chevron.right").font(.caption)
                    }
                    .frame(minHeight: 46)
                    .contentShape(Rectangle())
                }
                .padding(.leading, 52)
            }
        }
    }
}
