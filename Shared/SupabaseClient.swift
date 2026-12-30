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

// Only public configuration is bundled. The access token lives for this session.
@MainActor
final class SupabaseClient: FilmRemote {
    private struct Login: Decodable {
        struct User: Decodable { let id: UUID }
        let access_token: String
        let user: User
    }
    private static let session = URLSession(configuration: .ephemeral, delegate: RefuseRedirect(), delegateQueue: nil)
    private let project: CloudProject
    private let login: Login
    let email: String
    private var owner: String { login.user.id.uuidString.lowercased() }
    var scope: String { project.ref + "/" + owner }

    private init(project: CloudProject, login: Login, email: String) {
        self.project = project
        self.login = login
        self.email = email
    }

    static func register(project: CloudProject, email: String, password: String) async throws {
        let data = try JSONEncoder().encode(["email": email, "password": password])
        _ = try await request(project, path: "auth/v1/signup", body: data)
    }

    static func signIn(project: CloudProject, email: String, password: String) async throws -> SupabaseClient {
        let data = try JSONEncoder().encode(["email": email, "password": password])
        let result = try await request(project, path: "auth/v1/token?grant_type=password", body: data)
        return SupabaseClient(project: project, login: try JSONDecoder().decode(Login.self, from: result), email: email)
    }

    private static func request(_ project: CloudProject, path: String, body: Data?,
                                token: String? = nil, binary: Bool = false) async throws -> Data {
        guard let url = URL(string: "https://\(project.ref).supabase.co/\(path)") else { throw CloudError.configuration }
        var request = URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData)
        request.httpMethod = body == nil ? "GET" : "POST"
        request.setValue(project.publishableKey, forHTTPHeaderField: "apikey")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if binary { request.setValue("false", forHTTPHeaderField: "x-upsert") }
        request.setValue(binary ? "application/octet-stream" : "application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        let (data, response) = try await session.data(for: request)
        guard let status = (response as? HTTPURLResponse)?.statusCode else { throw CloudError.unavailable }
        if status == 401 || (token == nil && status == 400) { throw CloudError.signIn }
        if status == 413 { throw CloudError.tooLarge }
        guard (200..<300).contains(status) else { throw CloudError.unavailable }
        return data
    }

    private func post(_ path: String, _ fields: [String: Any]) async throws -> Data {
        try await Self.request(project, path: path, body: JSONSerialization.data(withJSONObject: fields),
                               token: login.access_token)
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
        _ = try await Self.request(project, path: "storage/v1/object/slate-files/\(owner)/\(file.sha256)",
                                   body: bytes, token: login.access_token, binary: true)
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
        try await Self.request(project, path: "storage/v1/object/authenticated/slate-files/\(owner)/\(file.sha256)",
                               body: nil, token: login.access_token)
    }
}
