import SwiftUI

struct PhoneWorkspace: View {
    @Environment(\.colorScheme) private var scheme
    @State private var openScene: String?
    @State private var section = Workspace.scenes

    var body: some View {
        let style = SlateStyle(scheme)
        TabView(selection: $section) {
            NavigationStack {
                ScrollView {
                    LazyVStack(spacing: 0) {
                        FilmHeading(size: 74).padding(.vertical, 20)
                        ForEach(FilmScene.datura) { scene in
                            Divider()
                            sceneRow(scene)
                        }
                    }
                    .padding(.horizontal, 22)
                }
                .background(style.canvas)
                .navigationTitle("Slate")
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
                    FoundationNotice(title: stage.rawValue, symbol: "film", detail: stage.description)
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
