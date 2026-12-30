import Foundation

struct CloudHead: Codable, Equatable {
    let revision: Int
    let snapshot: UUID
    let checksum: String
    let device: String
    let modified: String
}

enum CloudError: LocalizedError {
    case account, changed, signIn, unavailable, tooLarge, configuration
    var errorDescription: String? {
        switch self {
        case .account: "This device is linked to another Slate account. Sign in with the original account."
        case .changed: "The cloud copy changed. Check Sync before uploading. Your local work is still here."
        case .signIn: "Please sign in again with your Slate email and password."
        case .unavailable: "Couldn’t confirm the transfer. Check your connection and try again. Your local work is still here."
        case .tooLarge: "One of the files exceeds Slate’s 50 MB upload limit."
        case .configuration: "The Slate project settings are missing or invalid."
        }
    }
}

@MainActor
protocol FilmRemote {
    var scope: String { get }
    func head() async throws -> CloudHead?
    func stage(_ bytes: Data, file: FilmFile) async throws
    func publish(_ payload: Data, id: UUID, base: Int) async throws -> CloudHead
    func read(_ head: CloudHead) async throws -> Data
    func download(_ file: FilmFile) async throws -> Data
}

@MainActor
struct CloudTransfer {
    let local: LocalStore
    let remote: any FilmRemote
    var canSave: () -> Bool = { true }

    func inspect() async throws -> CloudHead? {
        guard local.transfer.scope == nil || local.transfer.scope == remote.scope else { throw CloudError.account }
        let head = try await remote.head()
        try Task.checkCancellation()
        guard let head else {
            guard local.revision == 0 else { throw CloudError.changed }
            return nil
        }
        guard head.revision > 0, head.revision >= local.revision, head.checksum.count == 64,
              head.revision != local.revision || head.snapshot == local.transfer.accepted
        else { throw CloudError.changed }
        if local.transfer.attempt?.id == head.snapshot {
            try local.acknowledge(scope: remote.scope, id: head.snapshot, digest: head.checksum, base: head.revision)
        }
        return head
    }

    @discardableResult
    func upload(expected: Int) async throws -> CloudHead {
        let head = try await inspect()
        let base = local.revision
        guard (head?.revision ?? 0) == base else { throw CloudError.changed }
        guard canSave(), expected == local.generation else { throw FilmError.stale }
        if let head, !local.pending { return head }
        let film = local.film
        let payload = try FilmPayload.encode(film)
        try checkSizes(film)
        var staged = Set<String>()
        for file in film.files where staged.insert(file.sha256).inserted {
            try Task.checkCancellation()
            try await remote.stage(local.files.read(file), file: file)
        }
        try Task.checkCancellation()
        guard canSave(), base == local.revision else { throw FilmError.stale }
        let id = UUID()
        try local.beginUpload(scope: remote.scope, id: id, digest: payload.digest, expected: expected)
        let published = try await remote.publish(payload, id: id, base: base)
        guard published.snapshot == id else { throw CloudError.changed }
        try local.acknowledge(scope: remote.scope, id: id, digest: published.checksum, base: published.revision)
        return published
    }

    func sync(reviewed: CloudHead, expected: Int) async throws {
        guard try await inspect() == reviewed else { throw CloudError.changed }
        guard canSave(), local.generation == expected else { throw FilmError.stale }
        if reviewed.revision == local.revision { return }
        let payload = try await remote.read(reviewed)
        guard payload.digest == reviewed.checksum else { throw FilmError.damaged }
        let film = try FilmPayload.decode(payload)
        try checkSizes(film)
        for file in film.files where (try? local.files.read(file)) == nil {
            try Task.checkCancellation()
            try local.files.materialize(await remote.download(file), as: file)
        }
        guard try await remote.head() == reviewed else { throw CloudError.changed }
        try Task.checkCancellation()
        guard canSave() else { throw FilmError.stale }
        try local.installSync(film, scope: remote.scope, base: reviewed.revision,
                              snapshot: reviewed.snapshot, expected: expected)
    }

    private func checkSizes(_ film: Film) throws {
        guard film.files.allSatisfy({ $0.size <= 50_000_000 }) else { throw CloudError.tooLarge }
    }
}
