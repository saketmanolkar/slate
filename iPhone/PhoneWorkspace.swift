import SwiftUI

struct PhoneWorkspace: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var session: FilmSession
    @State private var openScene: UUID?
    @State private var editing: FilmScene?
    @State private var section = Workspace.scenes

    var body: some View {
        let style = SlateStyle(scheme)
        TabView(selection: $section) {
            NavigationStack {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 0) {
                            FilmHeading(size: 74).padding(.vertical, 20)
                            ForEach(session.scenes) { scene in
                                VStack(spacing: 0) {
                                    Divider()
                                    sceneRow(scene)
                                }.id(scene.id)
                            }
                            Divider()
                            FilmAction(title: "Add scene") {
                                editing = FilmScene(number: session.film?.nextSceneNumber ?? "01", name: "", setting: "")
                            }.padding(.vertical)
                        }
                        .padding(.horizontal, 22)
                    }
                    .onChange(of: openScene) { _, id in
                        if let id {
                            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.22)) {
                                proxy.scrollTo(id, anchor: .top)
                            }
                        }
                    }
                }
                .background(style.canvas)
                .navigationTitle("Slate")
                .toolbar { CloudControls(); BackupMenu() }
                .navigationBarTitleDisplayMode(.inline)
                .sheet(item: $editing) { SceneEditor(scene: $0) }
            }
            .tabItem { Label("Scenes", systemImage: "list.bullet") }
            .tag(Workspace.scenes)

            NavigationStack {
                FilmPage(title: "Resources") {
                    ForEach(Resource.allCases, id: \.self) { item in
                        Divider()
                        NavigationLink {
                            if item == .screenplay {
                                ScreenplayPage()
                            } else {
                                ResourceLibrary(resource: item)
                            }
                        } label: {
                            HStack(spacing: 14) {
                                Image(systemName: item.symbol).frame(width: 24)
                                FilmRow(title: item.rawValue)
                            }.contentShape(Rectangle())
                        }.buttonStyle(.plain)
                    }
                    Divider()
                }
                .navigationTitle("Slate")
                .toolbar { CloudControls(); BackupMenu() }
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
            HStack(spacing: 14) {
                Text(scene.number).font(.largeTitle.weight(.light)).monospacedDigit()
                    .foregroundStyle(expanded ? SlateStyle.orange : SlateStyle(scheme).ink)
                VStack(alignment: .leading, spacing: 4) {
                    Text(scene.name).font(.body.weight(.semibold))
                    Text(scene.setting).font(.caption).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
                Image(systemName: expanded ? "minus" : "plus")
            }
            .multilineTextAlignment(.leading)
            .frame(minHeight: 76).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityValue(expanded ? "Expanded" : "Collapsed")
        if expanded {
            VStack(spacing: 0) {
                ForEach(Stage.allCases, id: \.self) { stage in
                    Divider()
                    NavigationLink {
                        destination(scene.id, stage)
                            .navigationTitle("\(scene.number)  /  \(scene.name)")
                            .navigationBarTitleDisplayMode(.inline)
                            .toolbar(.hidden, for: .tabBar)
                    } label: { FilmRow(title: stage.rawValue) }
                    .buttonStyle(.plain)
                }
                Button {
                    editing = scene
                } label: {
                    Label("Edit scene", systemImage: "pencil")
                        .font(.subheadline).frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                        .contentShape(Rectangle())
                }
            }.padding(.leading, 46).padding(.bottom, 12)
        }
    }

    @ViewBuilder
    private func destination(_ id: UUID, _ stage: Stage) -> some View {
        switch stage {
        case .script: LinkedScript(sceneID: id)
        case .pre: SceneBreakdown(sceneID: id)
        case .shoot: PhoneProduction(sceneID: id)
        case .post: FavouriteTakes(sceneID: id)
        }
    }
}
