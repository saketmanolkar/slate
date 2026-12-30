import SwiftUI

@main
struct SlateApp: App {
    @StateObject private var session = FilmSession()

    var body: some Scene {
        WindowGroup {
            FilmRoot()
                .environmentObject(session)
        }
        #if os(macOS)
        .defaultSize(width: 1024, height: 720)
        #endif
    }
}

private struct FilmRoot: View {
    @EnvironmentObject private var session: FilmSession
    @Environment(\.scenePhase) private var phase

    var body: some View {
        if session.film != nil {
            Group {
                #if os(macOS)
                MacWorkspace()
                #else
                PhoneWorkspace()
                #endif
            }
            .id(session.workspaceID)
            .alert("Starting data unavailable", isPresented: Binding(
                get: { session.seedError != nil }, set: { if !$0 { session.seedError = nil } }
            )) { Button("OK") { session.seedError = nil } } message: {
                Text(session.seedError ?? "")
            }
            .safeAreaInset(edge: .top) {
                if let error = session.failure {
                    HStack {
                        Label("Unsaved edits. \(error)", systemImage: "exclamationmark.triangle")
                        Spacer()
                        Button("Retry") { session.save() }
                    }
                    .font(.callout)
                    .padding()
                    .background(.regularMaterial)
                }
            }
            .onChange(of: phase) { _, value in
                if value != .active && session.failure != nil { session.save() }
            }
        } else {
            ContentUnavailableView {
                Label("Couldn’t open Slate", systemImage: "externaldrive.badge.exclamationmark")
            } description: {
                Text(session.failure ?? "Local storage is unavailable.")
            } actions: {
                Button("Try Again") { session.open() }
            }
        }
    }
}
