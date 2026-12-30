import SwiftUI
import UniformTypeIdentifiers

@MainActor
final class CloudAccount: ObservableObject {
    @Published var client: SupabaseClient?
    @Published var busy = false
}

private enum Direction: String, Identifiable {
    case upload = "Upload", sync = "Sync"
    var id: String { rawValue }
}

struct CloudControls: View {
    @EnvironmentObject private var session: FilmSession
    @EnvironmentObject private var account: CloudAccount
    @State private var direction: Direction?

    var body: some View {
        HStack {
            Button {
                direction = .upload
            } label: {
                Label("Upload", systemImage: "icloud.and.arrow.up")
                    .overlay(alignment: .topTrailing) {
                        if session.store?.pending == true {
                            Circle().fill(SlateStyle.orange).frame(width: 6, height: 6).offset(x: 4, y: -2)
                        }
                    }
            }
            .help(session.store?.pending == true ? "Upload local changes" : "Upload to Supabase")
            Button("Sync", systemImage: "icloud.and.arrow.down") { direction = .sync }
                .help("Review the cloud copy")
        }
        .disabled(account.busy || session.failure != nil)
        .sheet(item: $direction) { mode in TransferReview(mode: mode) }
    }
}

private struct TransferReview: View {
    let mode: Direction
    @EnvironmentObject private var session: FilmSession
    @EnvironmentObject private var account: CloudAccount
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var message: String?
    @State private var head: CloudHead?
    @State private var generation: Int?
    @State private var backup: BackupDocument?
    @State private var exporting = false
    @State private var creating = false
    @State private var restored = false
    private enum Field { case email, password }
    @FocusState private var focus: Field?

    private var accountFields: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Email")
            TextField("Email", text: $email, prompt: Text("you@example.com"))
                .textContentType(.emailAddress)
                .autocorrectionDisabled()
                #if os(iOS)
                .keyboardType(.emailAddress)
                .textInputAutocapitalization(.never)
                .submitLabel(.next)
                #endif
                .focused($focus, equals: .email)
                .onSubmit { focus = .password }
            Text("Password").padding(.top, 6)
            SecureField("Password", text: $password,
                        prompt: Text(creating ? "Choose a password" : "Enter your password"))
                .textContentType(creating ? .newPassword : .password)
                .focused($focus, equals: .password)
        }
        .labelsHidden()
        .textFieldStyle(.roundedBorder)
        .controlSize(.large)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 4)
        #if os(macOS)
        .onAppear { focus = .email }
        #endif
        .onChange(of: creating) { _, _ in focus = email.isEmpty ? .email : .password }
    }

    var body: some View {
        NavigationStack {
            Form {
                if let client = account.client, let local = session.store {
                    Section("This device") {
                        LabeledContent("Last synced revision", value: local.revision == 0 ? "None" : String(local.revision))
                        if let changed = local.transfer.edited {
                            Text("Last edit \(changed.formatted())")
                        }
                        if local.pending {
                            Label("Local changes awaiting upload", systemImage: "circle.fill")
                                .foregroundStyle(SlateStyle.orange)
                        }
                    }
                    Section("Supabase") {
                        if let head {
                            Text("Revision \(head.revision) · \(head.device)")
                            Text(timestamp(head.modified)).foregroundStyle(.secondary)
                        }
                        if let generation {
                            choices(client, local, generation)
                        } else {
                            Button("Check Cloud Copy") { review(client) }
                        }
                    }
                    Section {
                        Button("Sign Out on This Device") {
                            run {
                                try await client.signOut()
                                account.client = nil
                                clearReview()
                            }
                        }
                    } footer: { Text(client.email) }
                } else if !restored, CloudProject.bundled != nil {
                    if !account.busy { Button("Retry Saved Sign-In") { openAccount() } }
                } else if let project = CloudProject.bundled {
                    Section {
                        accountFields
                        Button(creating ? "Create Account" : "Sign In") {
                            run {
                                let address = email.trimmingCharacters(in: .whitespacesAndNewlines)
                                defer { password = "" }
                                if creating {
                                    try await SupabaseClient.register(project: project, email: address, password: password)
                                    creating = false
                                    message = "Check your email and confirm your address, then sign in here."
                                } else {
                                    let client = try await SupabaseClient.signIn(
                                        project: project, email: address, password: password,
                                        storage: SessionKeychain(project: project)
                                    )
                                    account.client = client
                                    try await check(client)
                                }
                            }
                        }
                        .disabled(email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || password.isEmpty)
                        .buttonStyle(.borderedProminent)
                        Button(creating ? "I Have an Account" : "New to Slate?") {
                            creating.toggle()
                            password = ""
                            message = nil
                        }
                    } header: { Text("Slate account") }
                    footer: { Text("Sign in once on each device with the same Slate account. Your session stays in Keychain. Upload sends your film only when you confirm.") }
                } else {
                    Text(CloudError.configuration.localizedDescription)
                }
                if account.busy { ProgressView(restored ? "Contacting Supabase…" : "Checking Keychain…") }
                if let message { Text(message).fixedSize(horizontal: false, vertical: true) }
            }
            .formStyle(.grouped)
            .disabled(account.busy)
            .navigationTitle(mode.rawValue)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }.disabled(account.busy)
                }
            }
        }
        #if os(macOS)
        .frame(width: 480, height: 530)
        #endif
        .interactiveDismissDisabled(account.busy)
        .fileExporter(isPresented: $exporting, document: backup, contentType: .json, defaultFilename: "Slate Backup") { result in
            backup = nil
            if case .failure(let error) = result { message = error.localizedDescription }
        }
        .onAppear { if !restored { openAccount() } }
    }

    @ViewBuilder private func choices(_ client: SupabaseClient, _ local: LocalStore, _ expected: Int) -> some View {
        if let head, head.revision > local.revision {
            if mode == .upload {
                Text("Upload blocked. A newer film is in the cloud. Close this window and choose Sync to review it.")
            } else {
                Text("Replace this device’s film with the cloud copy? Slate keeps one local copy under Backups → Restore Before Sync.")
                if local.pending { Text("Your edits won’t merge. Export them first if you need a permanent copy.").bold() }
            }
            Button("Export Local Backup…") {
                do {
                    backup = BackupDocument(data: try session.backup())
                    exporting = true
                } catch { message = error.localizedDescription }
            }
            if mode == .sync {
                Button("Replace Local Film", role: .destructive) {
                    run {
                        try await transfer(client).sync(reviewed: head, expected: expected)
                        session.refreshTransfer(replaced: true)
                        dismiss()
                    }
                }
            }
        } else if mode == .upload && (head == nil || local.pending) {
            Text("Upload the entire film, including scripts, documents and photos? Supabase keeps only the latest revision.")
            Button("Upload Film") {
                run {
                    let result = try await transfer(client).upload(expected: expected)
                    head = result
                    generation = local.generation
                    message = "Uploaded revision \(result.revision)."
                }
            }
        } else if head == nil {
            Text("No film in the cloud. Choose Upload on the device with your current work.")
        } else {
            Text(local.pending ? "No newer cloud copy. Your edits are still on this device." : "Up to date.")
        }
    }

    private func timestamp(_ value: String) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return (formatter.date(from: value) ?? ISO8601DateFormatter().date(from: value))?.formatted() ?? value
    }

    private func transfer(_ client: SupabaseClient) throws -> CloudTransfer {
        guard let store = session.store, session.failure == nil else { throw FilmError.stale }
        return CloudTransfer(local: store, remote: client) { session.failure == nil && session.store === store }
    }

    private func openAccount() {
        guard let project = CloudProject.bundled else { return }
        run {
            if account.client == nil {
                account.client = try await SupabaseClient.restore(
                    project: project, storage: SessionKeychain(project: project)
                )
            }
            restored = true
            if let client = account.client { try await check(client) }
        }
    }

    private func clearReview() {
        generation = nil
        head = nil
        message = nil
    }

    private func check(_ client: SupabaseClient) async throws {
        head = try await transfer(client).inspect()
        generation = session.generation
    }

    private func review(_ client: SupabaseClient) {
        run { try await check(client) }
    }

    private func run(_ action: @escaping @MainActor () async throws -> Void) {
        guard !account.busy else { return }
        account.busy = true
        message = nil
        Task { @MainActor in
            defer {
                account.busy = false
                session.refreshTransfer(replaced: false)
            }
            do { try await action() }
            catch {
                clearReview()
                if case CloudError.signIn = error {
                    account.client = nil
                    restored = true
                }
                message = error.localizedDescription
            }
        }
    }
}
