import Foundation
import SwiftData

@main
struct ImportChecks {
    static func rejects(_ operation: () throws -> Void) {
        do { try operation() } catch { return }
        fatalError("Unexpectedly accepted invalid input")
    }

    @MainActor static func main() throws {
        let root = URL(fileURLWithPath: CommandLine.arguments[1])
        let seed = URL(fileURLWithPath: CommandLine.arguments[2])
        func draft(_ name: String) throws -> Draft {
            try Draft(url: root.appendingPathComponent(name + ".fadein"))
        }
        for name in ["xml", "empty", "path", "entity", "large", "crc", "truncated"] {
            rejects { _ = try draft("invalid-" + name) }
        }
        let base = try draft("base")
        precondition(base.paragraphs.count == 6 && base.paragraphs[1].text == "First line & second line")
        print("Passed stored ZIP, XML scope, entities, size limit, path, CRC and truncation checks.")
        let url = root.appendingPathComponent("Revisions")
        let store = try LocalStore(root: url)
        var start = store.film
        start.scenes = []
        try store.save(start)
        var first = try Revision(film: start, draft: base, generation: store.generation)
        first.choices = [.new, .new, .new]
        try store.apply(first)
        var work = store.film
        work.scenes[0].preNotes = "Keep"
        work.scenes[0].wrapped = true
        try work.scenes[0].addShot()
        work.scenes[0].shots[0].logTake()
        work.scenes[0].shots[0].takes[0].favourite = true
        work.scenes[2].postNotes = "Omitted"
        try store.save(work)
        var invalid = work
        invalid.scenes[0].anchor = work.scenes[1].anchor
        rejects { try invalid.validate() }
        invalid.scenes[0].anchor = base.paragraphs[1].id
        rejects { try invalid.validate() }
        let stale = try Revision(film: start, draft: base, generation: 1)
        rejects { try store.apply(stale) }
        let ambiguous = try Revision(film: work, draft: draft("ambiguous"), generation: store.generation)
        precondition(ambiguous.choices == [.review, .review])
        let sameName = try Draft(bytes: draft("revision").bytes, filename: base.filename)
        var update = try Revision(film: work, draft: sameName, generation: store.generation)
        precondition(update.choices == [.existing(work.scenes[1].id), .review, .review])
        rejects { try store.apply(update) }
        update.choices[1] = .new
        update.choices[2] = update.choices[0]
        rejects { try store.apply(update) }
        precondition(store.film == work)
        update.choices[2] = .existing(work.scenes[0].id)
        precondition(update.omitted.map(\.id) == [work.scenes[2].id])
        try store.apply(update)
        let changed = store.film
        precondition(changed.scenes.count == 4 && changed.scenes[1].shots.isEmpty)
        precondition(changed.scenes[2].number == "03" && changed.scenes[2].id == work.scenes[0].id)
        precondition(changed.scenes[2].preNotes == "Keep" && changed.scenes[2].wrapped)
        precondition(changed.scenes[2].shots == work.scenes[0].shots)
        precondition(changed.scenes[3].archived && changed.scenes[3].postNotes == "Omitted")
        var returning = try Revision(film: changed, draft: base, generation: store.generation)
        returning.choices = [.existing(work.scenes[2].id), .existing(work.scenes[1].id), .existing(work.scenes[0].id)]
        let reinstated = try returning.applying(file: work.files[0])
        precondition(reinstated.scenes.filter { !$0.archived }.map(\.number) == ["01", "02", "03"])
        precondition(reinstated.scenes[0].postNotes == "Omitted")
        precondition(reinstated.scenes[2].shots == work.scenes[0].shots)
        let opened = try LocalStore(root: url)
        precondition(opened.hasScriptHistory && opened.film == changed)
        try opened.undoScript(expectedGeneration: opened.generation)
        precondition(opened.film == work)
        _ = try opened.exportBackup()
        print("Passed same-name update, ambiguous match, move, edit, insertion, archive, reinstatement, anchor validation, stale review and rollback.")
        guard FileManager.default.fileExists(atPath: seed.appendingPathComponent("index.json").path) else {
            print("Private seed absent. Skipping DATURA checks.")
            return
        }
        let oldURL = root.appendingPathComponent("Phase2")
        var legacy = Film.initial()
        legacy.scenes[3].preNotes = "Existing"
        try writePhaseTwo(legacy, at: oldURL)
        let local = try LocalStore(root: oldURL)
        try local.installSeed(from: seed)
        let film = local.film
        precondition(film.scenes.map(\.id) == legacy.scenes.map(\.id) && film.scenes[3].preNotes == "Existing")
        precondition(film.scenes.count == 11 && film.scenes.allSatisfy { $0.anchor != nil && $0.shots.isEmpty })
        precondition(film.screenplay?.paragraphs.count == 256)
        precondition(film.scenes.prefix(2).allSatisfy { !$0.categories.contains { $0.kind == .plain } })
        precondition(film.scenes.dropFirst(2).allSatisfy { $0.categories.contains { $0.label == "Continuity" } })
        precondition(film.locations.count == 18 && film.casting.count == 7 && film.props.count == 14)
        precondition(film.scenes(linkedTo: .location(film.locations[8].id)).map(\.number) == ["02", "08"])
        precondition(film.scenes(linkedTo: .prop(film.props[2].id)).map(\.number) == ["03", "04"])
        precondition(film.scenes(linkedTo: .prop(film.props[3].id)).contains { $0.number == "07" })
        let source = try local.files.read(film.files[0])
        let unchanged = try Revision(film: film, draft: Draft(bytes: source, filename: "current.fadein"), generation: local.generation)
        precondition(unchanged.selected == film.scenes.map(\.id))
        let again = try LocalStore(root: oldURL)
        try again.installSeed(from: seed)
        precondition(again.generation == local.generation && again.film == film)
        let dest = try LocalStore(root: root.appendingPathComponent("Restored"))
        try dest.restore(local.exportBackup(), expectedGeneration: 0)
        precondition(dest.film == film)
        print("Passed Phase 2 migration, 256 paragraphs, 11 anchors, 9 breakdowns, inventory, locations, casting and file restore.")
    }

    static func writePhaseTwo(_ film: Film, at url: URL) throws {
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let schema = Schema(versionedSchema: LocalSchema.self)
        let config = ModelConfiguration(schema: schema, url: url.appendingPathComponent("Slate.store"), cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)
        context.insert(LocalSchema.LocalFilm(payload: try FilmPayload.encode(film)))
        try context.save()
    }
}
