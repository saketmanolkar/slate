import Foundation

struct CloudProject: Decodable {
    let ref: String
    let publishableKey: String

    static var bundled: CloudProject? {
        guard let url = Bundle.main.resourceURL?.appendingPathComponent("Seed/Private/Cloud.json"),
              let data = try? Data(contentsOf: url),
              let project = try? JSONDecoder().decode(Self.self, from: data),
              project.ref.range(of: #"^[a-z0-9]{20}$"#, options: .regularExpression) != nil,
              project.publishableKey.hasPrefix("sb_publishable_") else { return nil }
        return project
    }
}

private final class RefuseRedirect: NSObject, URLSessionTaskDelegate {
    func urlSession(_ session: URLSession, task: URLSessionTask,
                    willPerformHTTPRedirection response: HTTPURLResponse, newRequest request: URLRequest,
                    completionHandler: @escaping (URLRequest?) -> Void) {
        completionHandler(nil)
    }
}

// Only the native account screen opts into persistence. CLI tests and
// disposable rehearsal clients never touch the personal app's Keychain item.
@MainActor
final class SupabaseClient: FilmRemote {
    private struct Login: Codable {
        struct User: Codable { let id: UUID }
        let access_token: String
        let refresh_token: String
        let expires_in: TimeInterval
        let expires_at: TimeInterval?
        let user: User
    }

    private struct Saved: Codable {
        let email: String
        let login: Login
        let expires: Date
        init(email: String, response: Data) throws {
            self.email = email
            login = try JSONDecoder().decode(Login.self, from: response)
            guard !login.access_token.isEmpty, !login.refresh_token.isEmpty else { throw CloudError.unavailable }
            expires = login.expires_at.map(Date.init(timeIntervalSince1970:)) ?? Date().addingTimeInterval(login.expires_in)
        }
    }

    private enum AuthFailure: Error { case unauthorized, revoked }
    private static let session = URLSession(configuration: .ephemeral, delegate: RefuseRedirect(), delegateQueue: nil)
    private let project: CloudProject
    private let storage: (any SessionStorage)?
    private let transport: URLSession
    private var saved: Saved
    private var refreshing: Task<Void, Error>?
    private var needsSave = false
    private var signedOut = false

    var email: String { saved.email }
    private var owner: String { saved.login.user.id.uuidString.lowercased() }
    var scope: String { project.ref + "/" + owner }

    private init(project: CloudProject, saved: Saved, storage: (any SessionStorage)?, transport: URLSession?) {
        self.project = project
        self.saved = saved
        self.storage = storage
        self.transport = transport ?? Self.session
    }

    static func restore(project: CloudProject, storage: any SessionStorage,
                        transport: URLSession? = nil) async throws -> SupabaseClient? {
        guard let data = try await storage.read() else { return nil }
        guard let saved = try? JSONDecoder().decode(Saved.self, from: data) else {
            try await storage.remove()
            throw CloudError.signIn
        }
        return SupabaseClient(project: project, saved: saved, storage: storage, transport: transport)
    }

    static func register(project: CloudProject, email: String, password: String) async throws {
        let data = try JSONEncoder().encode(["email": email, "password": password])
        _ = try await request(project, path: "auth/v1/signup", body: data, transport: session)
    }

    static func signIn(project: CloudProject, email: String, password: String,
                       storage: (any SessionStorage)? = nil, transport: URLSession? = nil) async throws -> SupabaseClient {
        let data = try JSONEncoder().encode(["email": email, "password": password])
        let result = try await request(project, path: "auth/v1/token?grant_type=password", body: data,
                                       transport: transport ?? session)
        let saved = try Saved(email: email, response: result)
        try await storage?.write(JSONEncoder().encode(saved))
        return SupabaseClient(project: project, saved: saved, storage: storage, transport: transport)
    }

    func signOut() async throws {
        // A refresh can rotate tokens. Let it finish before removing the local copy.
        _ = try? await refreshing?.value
        try await storage?.remove()
        signedOut = true
        // Offline sign-out must still forget the session. Never revoke the other device.
        _ = try? await Self.request(project, path: "auth/v1/logout?scope=local", body: Data("{}".utf8),
                                    transport: transport, token: saved.login.access_token)
    }

    private func persistIfNeeded() async throws {
        if needsSave {
            try await storage?.write(JSONEncoder().encode(saved))
            needsSave = false
        }
    }

    // A rotated refresh token must be written exactly once, even if several
    // operations encounter expiry together. Never erase it on transport errors.
    private func renew() async throws {
        if let refreshing { return try await refreshing.value }
        guard !signedOut else { throw CloudError.signIn }
        let task = Task { @MainActor in
            let data = try JSONEncoder().encode(["refresh_token": saved.login.refresh_token])
            do {
                let result = try await Self.request(project, path: "auth/v1/token?grant_type=refresh_token",
                                                    body: data, transport: transport)
                let updated = try Saved(email: email, response: result)
                guard updated.login.user.id == saved.login.user.id else { throw CloudError.account }
                saved = updated
                needsSave = true
                try await persistIfNeeded()
            } catch AuthFailure.revoked {
                try await storage?.remove()
                signedOut = true
                throw CloudError.signIn
            }
        }
        refreshing = task
        defer { refreshing = nil }
        try await task.value
    }

    private func authorized(_ path: String, body: Data?, binary: Bool = false) async throws -> Data {
        guard !signedOut else { throw CloudError.signIn }
        if saved.expires.timeIntervalSinceNow <= 60 {
            try await renew()
        } else {
            try await persistIfNeeded()
        }
        for attempt in 0...1 {
            try Task.checkCancellation()
            guard !signedOut else { throw CloudError.signIn }
            let token = saved.login.access_token
            do {
                return try await Self.request(project, path: path, body: body,
                                              transport: transport, token: token, binary: binary)
            } catch AuthFailure.unauthorized {
                guard attempt == 0 else { throw CloudError.unavailable }
                if saved.login.access_token == token { try await renew() }
            }
        }
        throw CloudError.unavailable
    }

    private static func request(_ project: CloudProject, path: String, body: Data?, transport: URLSession,
                                token: String? = nil, binary: Bool = false) async throws -> Data {
        guard let url = URL(string: "https://\(project.ref).supabase.co/\(path)") else { throw CloudError.configuration }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.httpMethod = body == nil ? "GET" : "POST"
        request.setValue(project.publishableKey, forHTTPHeaderField: "apikey")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if binary { request.setValue("false", forHTTPHeaderField: "x-upsert") }
        if path.hasPrefix("auth/v1/logout") { request.timeoutInterval = 5 }
        request.setValue(binary ? "application/octet-stream" : "application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        let (data, response) = try await transport.data(for: request)
        guard let status = (response as? HTTPURLResponse)?.statusCode else { throw CloudError.unavailable }
        if path == "auth/v1/token?grant_type=refresh_token", (400...499).contains(status) {
            let error = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
            let code = (error?["error_code"] ?? error?["error"]) as? String ?? ""
            if ["refresh_token_not_found", "refresh_token_already_used", "session_not_found", "session_expired",
                "user_not_found", "user_banned", "invalid_grant"].contains(code) { throw AuthFailure.revoked }
            throw CloudError.unavailable
        }
        if status == 401 && token != nil { throw AuthFailure.unauthorized }
        if token == nil && [400, 401].contains(status) { throw CloudError.signIn }
        if status == 413 { throw CloudError.tooLarge }
        guard (200..<300).contains(status) else { throw CloudError.unavailable }
        return data
    }

    private func post(_ path: String, _ fields: [String: Any]) async throws -> Data {
        try await authorized(path, body: JSONSerialization.data(withJSONObject: fields))
    }

    func head() async throws -> CloudHead? {
        let data = try await post("rest/v1/rpc/slate_head", [:])
        if (try JSONSerialization.jsonObject(with: data) as? [String: Any])?.isEmpty == true { return nil }
        return try JSONDecoder().decode(CloudHead.self, from: data)
    }

    func stage(_ bytes: Data, file: FilmFile) async throws {
        struct ObjectInfo: Decodable { let name: String }
        let list = try await post("storage/v1/object/list/slate-files",
                                  ["prefix": owner + "/", "search": file.sha256, "limit": 1])
        if try JSONDecoder().decode([ObjectInfo].self, from: list).first?.name == file.sha256 { return }
        _ = try await authorized("storage/v1/object/slate-files/\(owner)/\(file.sha256)",
                                   body: bytes, binary: true)
    }

    func publish(_ payload: Data, id: UUID, base: Int) async throws -> CloudHead {
        #if os(macOS)
        let device = "Mac"
        #else
        let device = "iPhone"
        #endif
        let data = try await post("rest/v1/rpc/slate_publish",
                                  ["p_base": base, "p_snapshot": id.uuidString, "p_device": device,
                                   "p_checksum": payload.digest, "p_payload": String(decoding: payload, as: UTF8.self)])
        if (try JSONSerialization.jsonObject(with: data) as? [String: Any])?["conflict"] as? Bool == true {
            throw CloudError.changed
        }
        return try JSONDecoder().decode(CloudHead.self, from: data)
    }

    func read(_ head: CloudHead) async throws -> Data {
        struct Snapshot: Decodable { let payload: String?; let snapshot: UUID? }
        let data = try await post("rest/v1/rpc/slate_read", ["p_revision": head.revision])
        let copy = try JSONDecoder().decode(Snapshot.self, from: data)
        guard let payload = copy.payload, copy.snapshot == head.snapshot else { throw CloudError.changed }
        return Data(payload.utf8)
    }

    func download(_ file: FilmFile) async throws -> Data {
        try await authorized("storage/v1/object/authenticated/slate-files/\(owner)/\(file.sha256)",
                               body: nil)
    }
}
