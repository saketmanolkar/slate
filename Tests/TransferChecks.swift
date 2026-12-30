import Foundation

@MainActor
private final class TestCloud: FilmRemote {
    var scope = "project/owner"
    var current: CloudHead?
    var payload = Data()
    var files: [String: Data] = [:]
    var offline = false
    var loseReply = false
    var onRead: (() throws -> Void)?
    var onPublish: (() throws -> Void)?
    var downloads = 0

    func head() throws -> CloudHead? {
        if offline { throw CloudError.unavailable }
        return current
    }

    func stage(_ bytes: Data, file: FilmFile) {
        files[file.sha256] = bytes
    }

    func publish(_ payload: Data, id: UUID, base: Int) throws -> CloudHead {
        guard (current?.revision ?? 0) == base else { throw CloudError.changed }
        self.payload = payload
        let result = CloudHead(revision: base + 1, snapshot: id, checksum: payload.digest,
                               device: "Mac", modified: "2026-12-30T10:12:00Z")
        current = result
        try onPublish?()
        if loseReply { throw CloudError.unavailable }
        return result
    }

    func read(_ head: CloudHead) throws -> Data {
        try onRead?()
        return payload
    }

    func download(_ file: FilmFile) throws -> Data {
        downloads += 1
        guard let bytes = files[file.sha256] else { throw FilmError.invalidFile }
        return bytes
    }
}

@main @MainActor
struct TransferChecks {
    static func fails(_ body: () async throws -> Void) async {
        do { try await body(); fatalError("Expected rejection") } catch {}
    }

    static func note(_ local: LocalStore, _ text: String) throws {
        var film = local.film
        film.scenes[0].preNotes = text
        try local.save(film)
    }

    static func main() async throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let desktop = root.appendingPathComponent("Mac")
        let mobile = root.appendingPathComponent("iPhone")
        let mac = try LocalStore(root: desktop)
        let phone = try LocalStore(root: mobile)
        let cloud = TestCloud()
        let a = CloudTransfer(local: mac, remote: cloud)
        let b = CloudTransfer(local: phone, remote: cloud)

        var film = mac.film
        let bytes = Data("example attachment".utf8)
        let file = try mac.files.store(bytes, kind: .pdf)
        film.files = [file]
        film.documents = [FilmDocument(name: "Example", fileID: file.id)]
        try mac.save(film)
        let first = try await a.upload(expected: mac.generation)
        precondition(!mac.pending && mac.revision == 1)
        try note(phone, "Precious original")
        let previous = phone.film
        await fails { try await b.upload(expected: phone.generation) }
        let original = cloud.payload
        cloud.payload = Data("bad".utf8)
        await fails { try await b.sync(reviewed: first, expected: phone.generation) }
        cloud.payload = original
        cloud.files.removeAll()
        await fails { try await b.sync(reviewed: first, expected: phone.generation) }
        cloud.files[file.sha256] = Data("corrupt".utf8)
        await fails { try await b.sync(reviewed: first, expected: phone.generation) }
        precondition(phone.film == previous && phone.pending && phone.revision == 0)
        cloud.files[file.sha256] = bytes
        try await b.sync(reviewed: first, expected: phone.generation)
        precondition(phone.film == mac.film && !phone.pending && phone.hasBeforeSync)
        let saved = try LocalStore(root: mobile)
        precondition(saved.revision == 1 && saved.hasBeforeSync)
        let fetched = try saved.files.read(file)
        precondition(fetched == bytes)
        let downloads = cloud.downloads

        try note(phone, "On set")
        try await b.sync(reviewed: first, expected: phone.generation)
        precondition(phone.pending && phone.film.scenes[0].preNotes == "On set")
        let second = try await b.upload(expected: phone.generation)
        try note(mac, "Other edit")
        await fails { try await a.upload(expected: mac.generation) }
        await fails { try await a.sync(reviewed: first, expected: mac.generation) }
        cloud.onRead = { try note(mac, "Typed during Sync") }
        await fails { try await a.sync(reviewed: second, expected: mac.generation) }
        cloud.onRead = nil
        precondition(mac.pending && mac.film.scenes[0].preNotes == "Typed during Sync")
        try await a.sync(reviewed: second, expected: mac.generation)
        precondition(mac.film == phone.film && cloud.downloads == downloads)
        try mac.restoreBeforeSync(expected: mac.generation)
        precondition(mac.pending && mac.film.scenes[0].preNotes == "Typed during Sync")
        try mac.undoRestore(expectedGeneration: mac.generation)
        precondition(mac.film == phone.film && mac.revision == 2)
        print("Passed two-way sync, reuse, integrity, divergent edits, review checks and backup recovery.")

        cloud.loseReply = true
        await fails { try await a.upload(expected: mac.generation) }
        cloud.loseReply = false
        let reopened = try LocalStore(root: desktop)
        let c = CloudTransfer(local: reopened, remote: cloud)
        _ = try await c.inspect()
        precondition(reopened.revision == 3 && !reopened.pending)
        try note(reopened, "New take")
        cloud.onPublish = { try note(reopened, "Later take") }
        try await c.upload(expected: reopened.generation)
        precondition(reopened.pending && reopened.revision == 4)
        cloud.offline = true
        await fails { try await c.upload(expected: reopened.generation) }
        cloud.offline = false
        cloud.scope = "project/other"
        await fails { _ = try await c.inspect() }
        let final = try LocalStore(root: desktop)
        precondition(final.pending && final.film.scenes[0].preNotes == "Later take")
        print("Passed lost reply after restart, edits during upload, offline retry safety and account binding.")
    }
}
