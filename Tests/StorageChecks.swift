import Foundation
import SwiftData

@main
struct StorageChecks {
    @MainActor static func main() throws {
        // Exercise the actual text bindings across a process exit, independent of any caches.
        if CommandLine.arguments.count == 3 {
            let root = URL(fileURLWithPath: CommandLine.arguments[2])
            let session = FilmSession(root: root)
            let id = session.scenes[3].id
            let before = session.note(\.preNotes, sceneID: id)
            let after = session.note(\.postNotes, sceneID: id)
            if CommandLine.arguments[1] == "write" {
                before.wrappedValue = "Before"
                after.wrappedValue = "After"
                before.wrappedValue += "\nEdit"
            } else {
                precondition(before.wrappedValue == "Before\nEdit" && after.wrappedValue == "After")
                precondition(session.scenes[2].preNotes.isEmpty && session.generation == 3)
                let exported = try session.backup()
                after.wrappedValue = "Newer"
                try rejects { try session.restore(exported, generation: 3) }
                try session.restore(exported, generation: 4)
                precondition(after.wrappedValue == "After")
                try session.restore(nil, generation: 5)
                precondition(after.wrappedValue == "Newer")
                let second = FilmSession(root: root)
                second.note(\.postNotes, sceneID: id).wrappedValue = "Concurrent"
                before.wrappedValue = "Retained draft"
                precondition(session.failure != nil && before.wrappedValue == "Retained draft")
                let rescued = try JSONDecoder().decode(FilmBackup.self, from: session.backup()).unpack()
                precondition(rescued.scenes[3].preNotes == "Retained draft")
                try rejects { try session.restore(exported, generation: 6) }
                let disk = try LocalStore(root: root)
                precondition(disk.film.scenes[3].postNotes == "Concurrent")
                return
            }
            precondition(session.failure == nil)
            return
        }
        let temp = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: temp) }
        try runShoot(at: temp.appendingPathComponent("Rehearsal"))
        for action in ["write", "read"] {
            let child = Process()
            child.executableURL = URL(fileURLWithPath: CommandLine.arguments[0])
            child.arguments = [action, temp.appendingPathComponent("Process").path]
            try child.run()
            child.waitUntilExit()
            precondition(child.terminationStatus == 0)
        }
        print("Passed cross-process note autosave, recovery and stale writer checks.")
        let original = temp.appendingPathComponent("Source")
        let other = temp.appendingPathComponent("Destination")
        let backupURL = temp.appendingPathComponent("Backup.json")
        var expected: Film
        do {
            let store = try LocalStore(root: original)
            precondition(!store.pending && store.generation == 0)
            var film = store.film
            precondition(film.scenes.allSatisfy { $0.shots.isEmpty && $0.categories.isEmpty })
            let prop = Prop(name: "Test bag")
            let photo = try store.files.store(Data("sample photo".utf8), kind: .photo)
            let pdf = try store.files.store(Data("sample document".utf8), kind: .pdf)
            let source = try store.files.store(Data("sample script".utf8), kind: .screenplay)
            let place = Location(name: "Test street", photoIDs: [photo.id])
            let heading = Screenplay.Paragraph(style: "Scene Heading", text: "TEST")
            film.files = [photo, pdf, source]
            film.screenplay = Screenplay(filename: "Example.fadein", fileID: source.id, paragraphs: [heading])
            film.documents = [FilmDocument(name: "Reference", fileID: pdf.id)]
            film.casting = [CastingEntry(character: "Visitor")]
            film.props = [prop]
            film.locations = [place]
            for i in [3, 6] {
                film.scenes[i].categories = [
                    BreakdownCategory(label: "Props", kind: .props, items: [BreakdownItem(value: .prop(prop.id))]),
                    BreakdownCategory(label: "Places", kind: .locations, items: [BreakdownItem(value: .location(place.id))]),
                    BreakdownCategory(label: "Continuity", kind: .plain, items: [BreakdownItem(value: .text("One, two"))])
                ]
            }
            var scene = film.scenes[3]
            scene.anchor = heading.id
            scene.preNotes = "Before\nSecond line"
            scene.postNotes = "After"
            let shotID = try scene.addShot()
            precondition(scene.shots[0].number == "04A")
            try rejects { try scene.addShot(number: "04a") }
            scene.shots[0].logTake()
            scene.shots[0].logTake()
            scene.shots[0].takes[1].favourite = true
            scene.shots[0].takes[1].notes = "Use ending"
            scene.shots[0].takes[1].filename = "test.mov"
            scene.shots[0].status = .reshoot
            try rejects { try scene.deleteShot(id: shotID) }
            try scene.addShot()
            scene.shots[1].status = .complete
            scene.shots[1].logTake()
            scene.shots[1].takes[0].favourite = true
            scene.wrapped = true
            film.scenes[3] = scene
            film.scenes[6].archived = true
            try store.save(film)
            try store.exportBackup().write(to: backupURL, options: .atomic)
            expected = film
        }
        let reopened = try LocalStore(root: original)
        precondition(reopened.film == expected && reopened.pending && reopened.generation == 1)
        let backup = try Data(contentsOf: backupURL)
        let restored = try LocalStore(root: other)
        let prior = restored.film
        try restored.restore(backup, expectedGeneration: 0)
        precondition(restored.film == expected && restored.hasPrevious)
        for file in expected.files {
            let a = try reopened.files.read(file)
            let b = try restored.files.read(file)
            precondition(a == b)
        }
        print("Passed disk reopen, backup and independent file restore.")
        let record = try JSONDecoder().decode(FilmBackup.self, from: backup)
        let wrongChecksum = FilmBackup(payload: record.payload, checksum: "", attachments: record.attachments)
        try rejects { try restored.restore(JSONEncoder().encode(wrongChecksum), expectedGeneration: 1) }
        // Block staging by putting a regular file in place of the temporary files directory.
        let blocked = try LocalStore(root: temp.appendingPathComponent("Blocked"))
        let clean = blocked.film
        try FileManager.default.removeItem(at: blocked.files.directory)
        try Data().write(to: blocked.files.directory)
        try rejects { try blocked.restore(backup, expectedGeneration: 0) }
        precondition(blocked.film == clean && !blocked.hasPrevious && !blocked.pending)
        try FileManager.default.removeItem(at: blocked.files.directory)
        let stillClean = try LocalStore(root: temp.appendingPathComponent("Blocked"))
        precondition(stillClean.film == clean && stillClean.generation == 0)
        var damaged = record.attachments
        damaged[expected.files[0].sha256] = Data("broken photo".utf8)
        for attachments in [damaged, [:]] {
            let bad = FilmBackup(payload: record.payload, checksum: record.checksum, attachments: attachments)
            try rejects { try restored.restore(JSONEncoder().encode(bad), expectedGeneration: 1) }
        }
        try rejects { try restored.restore(Data("bad input".utf8), expectedGeneration: 1) }
        try rejects { try restored.restore(backup, expectedGeneration: 0) }
        try rejects { _ = try FilmPayload.decode(Data(#"{"version":999}"#.utf8)) }
        var invalid = expected
        invalid.props = []
        try rejects { try restored.save(invalid) }
        invalid = expected
        invalid.scenes.append(expected.scenes[0])
        try rejects { try restored.save(invalid) }
        invalid = expected
        invalid.scenes[3].categories[0].items.append(BreakdownItem(value: .prop(expected.props[0].id)))
        try rejects { try restored.save(invalid) }
        invalid = expected
        invalid.scenes[3].shots[0].takes.append(Take(number: 2))
        try rejects { try restored.save(invalid) }
        let verified = try LocalStore(root: other)
        precondition(verified.film == expected && verified.generation == 1)
        try verified.undoRestore(expectedGeneration: 1)
        precondition(verified.film == prior)
        try verified.undoRestore(expectedGeneration: 2)
        precondition(verified.film == expected)
        print("Passed rejection, unchanged store and persisted rollback checks.")
        var changed = verified.film
        let bag = BreakdownValue.prop(changed.props[0].id)
        try rejects { try changed.deleteResource(bag) }
        changed.scenes[3].categories[0].items.removeAll()
        precondition(changed.scenes(linkedTo: bag).map(\.id) == [expected.scenes[6].id])
        changed.scenes[3].number = "04A"
        changed.scenes[3].wrapped = false
        changed.scenes[3].shots[0].takes[1].filename = "renamed.mov"
        let groups = changed.scenes[3].favouriteGroups
        precondition(groups.map(\.shot.id) == expected.scenes[3].shots.map(\.id))
        precondition(groups[0].takes.first?.filename == "renamed.mov")
        precondition(changed.scenes[3].remainingShots.count == 1)
        changed.scenes[3].shots[0].takes.removeLast()
        try verified.save(changed)
        var afterDelete = try LocalStore(root: other).film
        afterDelete.scenes[3].shots[0].logTake()
        precondition(afterDelete.scenes[3].shots[0].takes.map(\.number) == [1, 3])
        precondition(afterDelete.scenes[3].id == expected.scenes[3].id)
        afterDelete.scenes.removeAll()
        try verified.save(afterDelete)
        let empty = try LocalStore(root: other)
        precondition(empty.film.scenes.isEmpty)
        print("Passed link, favourite, numbering, identity and no-reseed checks.")
        let migrationRoot = temp.appendingPathComponent("Migration")
        try FileManager.default.createDirectory(at: migrationRoot, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: reopened.files.directory, to: migrationRoot.appendingPathComponent("Files"))
        try writeBaseline(expected, to: migrationRoot)
        let migrated = try LocalStore(root: migrationRoot)
        precondition(migrated.film == expected && migrated.generation == 0 && !migrated.hasPrevious)
        _ = try migrated.exportBackup()
        try migrated.save(afterDelete)
        let updated = try LocalStore(root: migrationRoot)
        precondition(updated.film == afterDelete && updated.generation == 1)
        print("Passed SwiftData lightweight migration and post-migration save.")
    }

    static func rejects(_ action: () throws -> Void) throws {
        do { try action() } catch { return }
        fatalError("Unexpectedly accepted invalid operation")
    }

    static func writeBaseline(_ film: Film, to root: URL) throws {
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
        let schema = Schema(versionedSchema: BaselineSchema.self)
        let config = ModelConfiguration(schema: schema, url: root.appendingPathComponent("Slate.store"),
                                        cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [config])
        let context = ModelContext(container)
        context.insert(BaselineSchema.LocalFilm(payload: try FilmPayload.encode(film)))
        try context.save()
    }

    @MainActor static func runShoot(at root: URL) throws {
        let session = FilmSession(root: root)
        let scene = session.scenes[3].id
        let other = session.scenes[6].id
        let prop = Prop(name: "Test bag", quantity: 1)
        let reference = BreakdownValue.prop(prop.id)
        var place = Location(name: "Test street")
        let image = try session.stage(Data("synthetic image".utf8), kind: .photo)
        place.photoIDs = [image.id]
        let shot = Shot(number: session.scenes[3].suggestedShotNumber)
        try session.edit { film in
            try film.saveProp(prop, links: [scene, other])
            film.files.append(image)
            try film.saveLocation(place, links: [scene, other])
            try film.scenes.update(scene) { scene in
                try scene.saveCategory(BreakdownCategory(label: "Sound", kind: .plain,
                    items: [BreakdownItem(value: .text("Room tone"))]))
                try scene.saveShot(shot)
            }
        }
        let before = session.generation
        try rejects { try session.edit { try $0.saveProp(Prop(name: " TEST BAG "), links: []) } }
        try rejects { try session.edit { try $0.scenes[3].saveShot(Shot(number: "04a")) } }
        try rejects { try session.edit { try $0.scenes[3].saveCategory(BreakdownCategory(label: "Sound", kind: .plain)) } }
        precondition(session.generation == before && session.scenes[3].shots.count == 1)
        try session.edit { try $0.scenes[3].saveTake(Take(number: 1), shotID: shot.id) }
        let second = Take(number: 2, favourite: true, notes: "Hold", filename: "clip.mov")
        try session.edit { film in
            try film.scenes[3].saveTake(second, shotID: shot.id)
            film.scenes[3].shots[0].status = .complete
            film.scenes[3].wrapped = true
        }
        try rejects { try session.edit { try $0.scenes[3].saveTake(Take(number: 3), shotID: shot.id) } }
        try rejects { try session.edit { try $0.scenes[3].saveShot(Shot(number: "04B")) } }
        let reopened = FilmSession(root: root)
        let saved = reopened.scenes[3]
        precondition(saved.wrapped && saved.remainingShots.isEmpty && saved.shots[0].takes.count == 2)
        precondition(saved.favouriteGroups.first?.takes == [second])
        let photo = try reopened.photo(image.id)
        precondition(photo == Data("synthetic image".utf8))
        try reopened.edit { film in
            film.scenes[3].wrapped = false
            film.scenes[3].shots[0].status = .reshoot
            try film.setLink(reference, sceneID: scene, linked: false)
            try film.setLink(reference, sceneID: other, linked: true)
            try film.saveScene(FilmScene(number: "04A", name: "New", setting: "Studio"))
        }
        precondition(reopened.scenes[4].number == "04A" && reopened.scenes[3].remainingShots.count == 1)
        precondition(reopened.film?.scenes(linkedTo: reference).map(\.id) == [other])
        let copy = try JSONDecoder().decode(FilmBackup.self, from: reopened.backup()).unpack()
        precondition(copy == reopened.film)
        try reopened.edit { film in
            try film.deleteResource(.location(place.id), confirmed: true)
            film.discardUnusedReferences()
        }
        precondition(reopened.film?.files.isEmpty == true)
        print("Passed offline shot, take, wrap, favourites, reopen, reshoot, links, photo backup and validation.")
    }
}
