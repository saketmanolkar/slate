import SwiftUI
import PDFKit

struct Breakdown: View {
    let scene: FilmScene
    let film: Film
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !scene.categories.contains(where: { $0.kind == .plain }) {
                Text("No breakdown yet.").foregroundStyle(.secondary)
            }
            ForEach(scene.categories) { category in
                Divider()
                Text(category.label).font(.headline)
                if category.items.isEmpty { Text("None").foregroundStyle(.secondary) }
                ForEach(category.items) { item in
                    Text(label(item.value)).fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
    }

    private func label(_ value: BreakdownValue) -> String {
        switch value {
        case .text(let text): return text
        case .prop(let id): return film.props.first { $0.id == id }?.name ?? "Missing prop"
        case .location(let id): return film.locations.first { $0.id == id }?.name ?? "Missing location"
        }
    }
}

struct FilmResources: View {
    let resource: Resource
    @EnvironmentObject private var session: FilmSession
    @Environment(\.colorScheme) private var scheme
    @State private var document: FilmDocument?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            #if os(macOS)
            Text(resource.rawValue).font(.title.bold())
            #endif
            if resource == .screenplay {
                ScreenplayResource()
            } else if let film = session.film {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 14) {
                        rows(film)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
        #if os(iOS)
        .padding(.horizontal, 18)
        .padding(.top, 12)
        .navigationTitle(resource.rawValue)
        .navigationBarTitleDisplayMode(.inline)
        #endif
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(SlateStyle(scheme).canvas)
        .sheet(item: $document) { file in
            NavigationStack {
                Group {
                    if let pdf = try? session.document(file) {
                        PDFReader(document: pdf)
                    } else {
                        ContentUnavailableView("Couldn’t open this PDF", systemImage: "doc")
                    }
                }
                .navigationTitle(file.name)
                .toolbar {
                    ToolbarItem(placement: .confirmationAction) { Button("Done") { document = nil } }
                }
            }
            #if os(macOS)
            .frame(minWidth: 550, minHeight: 620)
            #endif
        }
    }

    @ViewBuilder private func rows(_ film: Film) -> some View {
        switch resource {
        case .screenplay: EmptyView()
        case .documents:
            if film.documents.isEmpty { Text("No documents yet.") }
            ForEach(film.documents) { file in
                Button { document = file } label: {
                    Label(file.name, systemImage: "doc.richtext").frame(minHeight: 44)
                }
            }
        case .props:
            if film.props.isEmpty { Text("No props yet.") }
            ForEach(film.props) { prop in
                entry(prop.name, prop.notes, film.scenes(linkedTo: .prop(prop.id)))
            }
        case .locations:
            if film.locations.isEmpty { Text("No locations yet.") }
            ForEach(film.locations) { place in
                entry(place.name, place.address, film.scenes(linkedTo: .location(place.id)))
            }
        case .casting:
            if film.casting.isEmpty { Text("No casting entries yet.") }
            ForEach(film.casting) { role in
                entry(role.character, [role.requirement, role.person].filter { !$0.isEmpty }.joined(separator: " · "), [])
            }
        }
    }

    @ViewBuilder private func entry(_ name: String, _ detail: String, _ scenes: [FilmScene]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(name).font(.headline)
            if !detail.isEmpty { Text(detail).font(.callout) }
            if !scenes.isEmpty {
                Text(scenes.map { $0.number + ($0.archived ? " (archived)" : "") }.joined(separator: " · "))
                    .font(.caption.monospacedDigit()).foregroundStyle(.secondary)
            }
        }.textSelection(.enabled)
        Divider()
    }
}

private struct PDFReader {
    let document: PDFDocument
    func makeReader() -> PDFView {
        let reader = PDFView()
        reader.document = document
        reader.autoScales = true
        return reader
    }
}

#if os(macOS)
extension PDFReader: NSViewRepresentable {
    func makeNSView(context: Context) -> PDFView { makeReader() }
    func updateNSView(_ view: PDFView, context: Context) {}
}
#else
extension PDFReader: UIViewRepresentable {
    func makeUIView(context: Context) -> PDFView { makeReader() }
    func updateUIView(_ view: PDFView, context: Context) {}
}
#endif
