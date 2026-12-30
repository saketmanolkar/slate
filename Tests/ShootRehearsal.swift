// Compiled only in the temporary project made by run_shoot_rehearsal.py.
import SwiftUI
import PDFKit
import ImageIO

private final class OfflineProtocol: URLProtocol {
    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func startLoading() {
        client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
    }
    override func stopLoading() {}
}

enum RehearsalNetwork {
    static var configuration: URLSessionConfiguration {
        let config = URLSessionConfiguration.ephemeral
        if CommandLine.arguments.contains("--offline") { config.protocolClasses = [OfflineProtocol.self] }
        return config
    }
}

@main
struct ShootRehearsal: App {
    @StateObject private var session = FilmSession()
    @StateObject private var account = CloudAccount()
    var body: some Scene {
        WindowGroup {
            FilmRoot()
                .environmentObject(session).environmentObject(account)
                .task { await Rehearsal.run(session) }
        }
    }
}

@MainActor
private enum Rehearsal {
    static let root = LocalStore.defaultRoot
    static let title = "REHEARSAL"
    static let prep = "Bring the brass key."
    static let post = "Cut on the turn."
    static let picture = Data(base64Encoded: "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=")!

    static func check(_ ok: Bool, line: Int = #line) throws {
        if !ok { throw EditError("Rehearsal check failed at line \(line)") }
    }

    static func run(_ session: FilmSession) async {
        guard Bundle.main.bundleIdentifier?.hasPrefix("com.saketmanolkar.slate.shootcheck.") == true,
              let step = CommandLine.arguments.first(where: { $0.hasPrefix("--step=") })?.dropFirst(7) else { return }
        let result: String
        do {
            guard let store = session.store else { throw FilmError.damaged }
            try await perform(String(step), session, store)
            try check(session.failure == nil && session.film == store.film)
            let digest = try FilmPayload.encode(store.film).digest
            result = "PASS \(step) \(store.revision) \(store.pending) \(digest)"
        } catch {
            result = "FAIL \(step) \(error.localizedDescription)"
        }
        try? Data(result.utf8).write(to: root.appendingPathComponent("result.txt"), options: .atomic)
    }

    static func prepare(_ s: FilmSession) throws {
        let draft = try Draft(url: root.appendingPathComponent("example.fadein"))
        let screenplay = try s.stage(draft.bytes, kind: .screenplay)
        let image = try s.stage(picture, kind: .photo)
        let pdf = NSMutableData()
        var page = CGRect(x: 0, y: 0, width: 180, height: 100)
        guard let consumer = CGDataConsumer(data: pdf),
              let context = CGContext(consumer: consumer, mediaBox: &page, nil) else { throw FilmError.invalidFile }
        context.beginPDFPage(nil)
        context.fill(CGRect(x: 10, y: 10, width: 50, height: 40))
        context.endPDFPage()
        context.closePDF()
        let document = try s.stage(pdf as Data, kind: .pdf)
        let scene = FilmScene(number: "04", name: "Arrival", setting: "INT. STUDIO", anchor: draft.paragraphs[0].id)
        let other = FilmScene(number: "07", name: "Return", setting: "EXT. GARDEN", anchor: draft.paragraphs[2].id)
        try s.edit { film in
            film = Film(id: UUID(), title: title, scenes: [scene, other])
            film.files = [screenplay, document, image]
            film.screenplay = Screenplay(filename: draft.filename, fileID: screenplay.id, paragraphs: draft.paragraphs)
            film.documents = [FilmDocument(name: "Floor plan", fileID: document.id)]
            try film.saveProp(Prop(name: "Brass key", quantity: 1), links: [scene.id, other.id])
            try film.saveLocation(Location(name: "Studio", status: .confirmed, photoIDs: [image.id]), links: [scene.id])
            film.casting = [CastingEntry(character: "Visitor")]
        }
        s.note(\.preNotes, sceneID: scene.id).wrappedValue = prep
    }

    static func verify(_ s: FilmSession, shot: Bool) throws {
        guard let film = s.film, film.title == title, film.scenes.count == 2,
              let scene = film.scenes.first, let script = film.screenplay, let store = s.store,
              let source = film.files.first(where: { $0.id == script.fileID }),
              let prop = film.props.first, let place = film.locations.first,
              let photo = place.photoIDs.first, let doc = film.documents.first else { throw FilmError.damaged }
        try check(scene.preNotes == prep && scene.number == "04" && film.casting.first?.character == "Visitor")
        try check(film.scenes(linkedTo: .prop(prop.id)).map(\.number) == ["04", "07"])
        try check(film.scenes(linkedTo: .location(place.id)).map(\.number) == ["04"])
        let bytes = try s.photo(photo)
        try check(bytes == picture && CGImageSourceCreateWithData(bytes as CFData, nil).flatMap {
            CGImageSourceCreateImageAtIndex($0, 0, nil)
        } != nil)
        try check(try s.document(doc).pageCount == 1)
        let parsed = try Draft(bytes: store.files.read(source), filename: script.filename)
        try check(parsed.paragraphs.map(\.text) == script.paragraphs.map(\.text))
        try check(film.scenes.compactMap(\.anchor) == script.paragraphs.filter { $0.style == "Scene Heading" }.map(\.id))
        guard shot else { try check(!scene.wrapped && scene.shots.isEmpty); return }
        try check(scene.postNotes == post && scene.wrapped && scene.remainingShots.isEmpty)
        try check(scene.shots.map(\.number) == ["04A", "04B"] && scene.shots.map { $0.takes.count } == [2, 2])
        try check(scene.favouriteGroups.map { $0.shot.number } == ["04A", "04B"])
        let favourites = scene.favouriteGroups.flatMap(\.takes)
        try check(favourites.map(\.filename) == ["A002.mov", "B002.mov"])
        try check(favourites.map(\.notes) == ["Best entrance", "Clean pickup"] && favourites.map(\.number) == [2, 2])
        try check(scene.shots[1].takes[0].notes == "Missed focus")
    }

    static func shoot(_ s: FilmSession) throws {
        let id = s.scenes[0].id
        for (index, label) in ["Wide", "Insert"].enumerated() {
            let shot = Shot(number: s.scenes[0].suggestedShotNumber, description: label)
            try s.edit { try $0.scenes[0].saveShot(shot) }
            try s.edit { try $0.scenes[0].saveTake(Take(number: 1, notes: index == 0 ? "" : "Missed focus"), shotID: shot.id) }
            if index == 1 {
                try s.edit { $0.scenes[0].shots[index].status = .reshoot }
                try check(s.scenes[0].remainingShots.map(\.number) == ["04B"])
            }
            let take = Take(number: 2, favourite: true, notes: index == 0 ? "Best entrance" : "Clean pickup",
                            filename: index == 0 ? "A002.mov" : "B002.mov")
            try s.edit { try $0.scenes[0].saveTake(take, shotID: shot.id) }
            try s.edit { $0.scenes[0].shots[index].status = .complete }
        }
        s.note(\.postNotes, sceneID: id).wrappedValue = post
        try s.edit { $0.scenes[0].wrapped = true }
    }

// A separate exercise uses an empty disposable account. Each step runs
    // in a fresh process, with credentials supplied only at the first launch.
    static func sessionCheck(_ step: String) async throws {
        guard let project = CloudProject.bundled else { throw CloudError.configuration }
        let keychain = SessionKeychain(project: project)
        let login = root.appendingPathComponent("login.json")
        if step == "account-login" {
            let auth = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: login))
            try FileManager.default.removeItem(at: login)
            guard let email = auth["email"], let password = auth["password"],
                  email.hasSuffix("@example.invalid") else { throw CloudError.configuration }
            let client = try await SupabaseClient.signIn(project: project, email: email, password: password, storage: keychain)
            try check(try await client.head() == nil)
            guard let saved = try await keychain.read() else { throw FilmError.damaged }
            try check(saved.range(of: Data(password.utf8)) == nil)
            return
        }
        try check(!FileManager.default.fileExists(atPath: login.path))
        if step == "account-empty" {
            try check(try await keychain.read() == nil)
            return
        }
        guard let original = try await keychain.read(),
              var saved = try JSONSerialization.jsonObject(with: original) as? [String: Any],
              let previous = saved["login"] as? [String: Any] else { throw FilmError.damaged }
        if step == "account-offline" || step == "account-refresh" {
            // Expire only our local deadline. Supabase still issues and verifies real tokens.
            saved["expires"] = 0
            try await keychain.write(JSONSerialization.data(withJSONObject: saved))
        }
        guard let client = try await SupabaseClient.restore(project: project, storage: keychain),
              client.email.hasSuffix("@example.invalid") else { throw FilmError.damaged }
        switch step {
        case "account-offline":
            let before = try await keychain.read()
            do {
                _ = try await client.head()
                throw FilmError.damaged
            } catch let error as URLError where error.code == .notConnectedToInternet {}
            try check(try await keychain.read() == before)
        case "account-refresh":
            async let first = client.head()
            async let second = client.head()
            let results = try await (first, second)
            try check(results.0 == nil && results.1 == nil)
            guard let updated = try await keychain.read(),
                  let next = try JSONSerialization.jsonObject(with: updated) as? [String: Any],
                  let token = next["login"] as? [String: Any] else { throw FilmError.damaged }
            try check(token["refresh_token"] as? String != previous["refresh_token"] as? String)
        case "account-logout":
            try check(try await client.head() == nil)
            try await client.signOut()
            try check(try await keychain.read() == nil)
        default: throw FilmError.stale
        }
    }

    static func perform(_ step: String, _ s: FilmSession, _ store: LocalStore) async throws {
        if step.hasPrefix("account-") { return try await sessionCheck(step) }
        let backup = root.appendingPathComponent("export.json")
        if CommandLine.arguments.contains("--offline") {
            guard let project = CloudProject.bundled else { throw CloudError.configuration }
            // Use the actual transport with a test-only URLProtocol. No real credentials are available offline.
            do {
                _ = try await SupabaseClient.signIn(project: project, email: "probe@example.invalid", password: "")
                throw FilmError.damaged
            } catch let error as URLError where error.code == .notConnectedToInternet {}
            switch step {
            case "shoot":
                try verify(s, shot: false)
                try shoot(s)
            case "restart", "reinstall":
                try check(store.revision == 1 && store.pending)
                try s.backup().write(to: backup, options: .atomic)
            case "restore":
                try check(store.generation == 0 && store.revision == 0 && store.film.files.isEmpty)
                try s.restore(Data(contentsOf: backup), generation: 0)
                try check(store.pending)
            case "review": try check(store.revision == 2 && !store.pending)
            default: throw FilmError.stale
            }
            try verify(s, shot: true)
            return
        }

        let url = root.appendingPathComponent("login.json")
        let auth = try JSONDecoder().decode([String: String].self, from: Data(contentsOf: url))
        try FileManager.default.removeItem(at: url)
        guard let project = CloudProject.bundled, let email = auth["email"], let password = auth["password"],
              email.hasSuffix("@example.invalid") else { throw CloudError.configuration }
        let client = try await SupabaseClient.signIn(project: project, email: email, password: password)
        let transfer = CloudTransfer(local: store, remote: client)
        switch step {
        case "prepare":
            try check(store.generation == 0)
            try check(try await transfer.inspect() == nil)
            try prepare(s)
            try verify(s, shot: false)
            let response = try await transfer.upload(expected: s.generation)
            try check(response.revision == 1 && response.device == "Mac")
        case "upload":
            try verify(s, shot: true)
            try check(store.revision == 1 && store.pending)
            let response = try await transfer.upload(expected: s.generation)
            try check(response.revision == 2 && response.device == "iPhone")
        case "sync", "post", "recover":
            let first = step == "sync"
            if step != "post" { try check(store.generation == 0 && store.film.files.isEmpty) }
            guard let head = try await transfer.inspect() else { throw CloudError.changed }
            try check(head.revision == (first ? 1 : 2) && head.device == (first ? "Mac" : "iPhone"))
            try await transfer.sync(reviewed: head, expected: s.generation)
            s.refreshTransfer(replaced: true)
            try verify(s, shot: !first)
        default: throw FilmError.stale
        }
        try check(!store.pending)
    }
}
