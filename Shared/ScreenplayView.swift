import SwiftUI
import UniformTypeIdentifiers

struct LinkedScript: View {
    let sceneID: UUID
    @EnvironmentObject private var session: FilmSession

    var body: some View {
        if let script = session.film?.screenplay,
           let anchor = session.scenes.first(where: { $0.id == sceneID })?.anchor {
            ScriptReader(script: script, anchor: anchor)
        } else {
            ContentUnavailableView("No linked heading", systemImage: "doc.text",
                                   description: Text("Open Screenplay in Resources to read or update the script."))
        }
    }
}

struct ScriptReader: View {
    let script: Screenplay
    let anchor: UUID?
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { bounds in
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(script.paragraphs) { p in
                            paragraph(p).id(p.id)
                        }
                        // The last short scene can also start at the top of the reader.
                        Color.clear.frame(height: max(0, bounds.size.height - 100))
                    }
                    .frame(maxWidth: 690, alignment: .leading)
                    .padding(.horizontal, 22)
                    .padding(.top, 16)
                    .frame(maxWidth: .infinity)
                    .textSelection(.enabled)
                }
                .task(id: anchor) {
                    await Task.yield()
                    if let anchor { proxy.scrollTo(anchor, anchor: .top) }
                }
            }
        }
        .background(SlateStyle(scheme).canvas)
    }

    private func paragraph(_ p: Screenplay.Paragraph) -> some View {
        let heading = p.style == "Scene Heading"
        let center = ["Character", "Parenthetical"].contains(p.style)
        let right = p.style == "Transition"
        let dialogue = p.style == "Dialogue"
        return Text(p.text.isEmpty ? " " : p.text)
            .font(.system(.body, design: .monospaced))
            .fontWeight(heading || p.style == "Shot" ? .bold : .regular)
            .multilineTextAlignment(center ? .center : right ? .trailing : .leading)
            .padding(.horizontal, dialogue ? 28 : 0)
            .frame(maxWidth: .infinity, alignment: center ? .center : right ? .trailing : .leading)
            .padding(.top, heading ? 18 : (dialogue || p.style == "Parenthetical") ? 2 : 12)
            .accessibilityAddTraits(heading ? .isHeader : [])
    }
}

struct ScreenplayResource: View {
    @EnvironmentObject private var session: FilmSession
    @State private var picking = false
    @State private var review: Revision?
    @State private var errorText: String?
    @State private var reverting = false
    @State private var generation = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let script = session.film?.screenplay {
                Text(script.filename).font(.caption).foregroundStyle(.secondary)
            }
            HStack {
                Button(session.film?.screenplay == nil ? "Import Screenplay…" : "Update Screenplay…") {
                    picking = true
                }
                if session.hasScriptHistory {
                    Button("Revert…") {
                        generation = session.generation
                        reverting = true
                    }
                }
            }.disabled(session.failure != nil)
            Divider()
            if let script = session.film?.screenplay {
                ScriptReader(script: script, anchor: nil)
            } else {
                ContentUnavailableView("No screenplay", systemImage: "doc.text",
                                       description: Text("Choose a .fadein file to review its scenes."))
            }
        }
        .fileImporter(isPresented: $picking, allowedContentTypes: [.data]) { result in
            do {
                let url = try result.get()
                let scoped = url.startAccessingSecurityScopedResource()
                defer { if scoped { url.stopAccessingSecurityScopedResource() } }
                guard let film = session.film else { throw FilmError.damaged }
                review = try Revision(film: film, draft: Draft(url: url), generation: session.generation)
            } catch { errorText = error.localizedDescription }
        }
        .sheet(item: $review) { revision in
            RevisionReview(revision: revision)
        }
        .alert("Revert the whole film?", isPresented: $reverting) {
            Button("Cancel", role: .cancel) {}
            Button("Revert", role: .destructive) {
                do { try session.undoScript(generation: generation) }
                catch { errorText = error.localizedDescription }
            }
        } message: {
            Text("This restores the script, notes, takes and resources from before the last screenplay change. The current film becomes the rollback copy.")
        }
        .alert("Screenplay unchanged", isPresented: Binding(
            get: { errorText != nil }, set: { if !$0 { errorText = nil } }
        )) { Button("OK") { errorText = nil } } message: { Text(errorText ?? "") }
    }
}

private struct RevisionReview: View {
    @State var revision: Revision
    @State private var errorText: String?
    @State private var confirming = false
    @EnvironmentObject private var session: FilmSession
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section {
                    Text(revision.draft.filename).font(.headline)
                    Text("Match each heading to keep its notes, breakdown and takes. Only exact, unique matches are preselected.")
                    if Set(revision.selected).count != revision.selected.count {
                        Label("An original scene can only be used once.", systemImage: "exclamationmark.triangle")
                    }
                }
                ForEach(revision.blocks.indices, id: \.self) { index in
                    row(index)
                }
                if !revision.omitted.isEmpty {
                    Section("Will be archived") {
                        ForEach(revision.omitted) { scene in
                            Text("\(scene.number)   \(scene.name)")
                        }
                    }
                }
            }
            .navigationTitle("Review screenplay")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Apply") { confirming = true }.disabled(!revision.canApply)
                }
            }
            .alert("Apply screenplay?", isPresented: $confirming) {
                Button("Cancel", role: .cancel) {}
                Button("Apply") {
                    do { try session.apply(revision); dismiss() }
                    catch { errorText = error.localizedDescription }
                }
            } message: {
                Text("\(revision.blocks.count) scenes in this draft. \(revision.omitted.count) will be archived. The current film replaces the prior screenplay rollback copy.")
            }
            .alert("Screenplay unchanged", isPresented: Binding(
                get: { errorText != nil }, set: { if !$0 { errorText = nil } }
            )) { Button("OK") { errorText = nil } } message: { Text(errorText ?? "") }
        }
        #if os(macOS)
        .frame(minWidth: 560, idealWidth: 650, minHeight: 480, idealHeight: 650)
        #endif
    }

    private func row(_ index: Int) -> some View {
        let block = revision.blocks[index]
        let choice = revision.choices[index]
        return VStack(alignment: .leading, spacing: 8) {
            Text("\(index+1)   \(revision.summary(index))").font(.caption.weight(.semibold))
                .foregroundStyle(choice == .review ? Color.orange : Color.secondary)
            Text(block.heading.text).font(.headline)
            Text(block.excerpt).font(.caption)
            Picker("Link to", selection: $revision.choices[index]) {
                Text("Choose…").tag(Revision.Match.review)
                Text("New scene").tag(Revision.Match.new)
                ForEach(revision.suggestions(index)) { scene in
                    Text("\(scene.number)   \(scene.name)\(scene.archived ? " · Archived" : "")")
                        .tag(Revision.Match.existing(scene.id))
                }
            }.pickerStyle(.menu)
            if case .existing(let id) = choice, let old = revision.prior[id] {
                DisclosureGroup("Compare scene text") {
                    comparison("Previous", old)
                    comparison("Incoming", block)
                }
            }
        }
        .padding(.vertical, 8)
    }

    private func comparison(_ label: String, _ block: ScriptBlock) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.headline)
            Text(([block.heading] + block.body).map(\.text).joined(separator: "\n"))
                .font(.system(.callout, design: .monospaced)).textSelection(.enabled)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
