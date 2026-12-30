import Foundation

@main @MainActor
struct HostedChecks {
    static func main() async throws {
        // Requires a disposable test identity with no prior film. Never read the device store.
        let config = try JSONDecoder().decode(CloudProject.self, from: Data(contentsOf: URL(fileURLWithPath: "Seed/Private/Cloud.json")))
        guard let email = ProcessInfo.processInfo.environment["SLATE_TEST_EMAIL"],
              email.hasSuffix("@example.invalid"), let password = readLine() else { throw CloudError.configuration }
        let host = try await SupabaseClient.signIn(project: config, email: email, password: password)
        let second = try await SupabaseClient.signIn(project: config, email: email, password: password)
        guard try await host.head() == nil, host.scope == second.scope else { throw CloudError.changed }
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        let a = try LocalStore(root: root.appendingPathComponent("a"))
        let b = try LocalStore(root: root.appendingPathComponent("b"))
        let x = CloudTransfer(local: a, remote: host)
        let y = CloudTransfer(local: b, remote: second)
        var copy = Film(id: UUID(), title: "Example", scenes: [FilmScene(number: "1", name: "Sample", setting: "Studio")])
        let bytes = Data("Synthetic attachment".utf8)
        let file = try a.files.store(bytes, kind: .pdf)
        copy.files = [file]
        copy.documents = [FilmDocument(name: "Test", fileID: file.id)]
        try a.save(copy)
        let first = try await x.upload(expected: a.generation)
        try await y.sync(reviewed: first, expected: b.generation)
        let received = try b.files.read(file)
        precondition(b.film == copy && bytes == received)
        copy.scenes[0].postNotes = "Test note"
        try b.save(copy)
        let next = try await y.upload(expected: b.generation)
        do {
            _ = try await x.upload(expected: a.generation)
            fatalError("Stale upload accepted")
        } catch CloudError.changed {}
        try await x.sync(reviewed: next, expected: a.generation)
        precondition(a.film == copy && next.revision == 2)
        let reopened = try LocalStore(root: root.appendingPathComponent("a"))
        try reopened.restoreBeforeSync(expected: reopened.generation)
        precondition(reopened.film.scenes[0].postNotes.isEmpty && reopened.pending)
        print("Hosted checks passed for login, storage, both directions, stale rejection, restart and recovery.")
    }
}
