# Slate · Architecture

## Agreed direction

Use Xcode and a shared Swift codebase for native SwiftUI apps on macOS and iPhone. Each device has its own SwiftData store and local files. Use Supabase PostgreSQL for a complete film snapshot and private Supabase Storage for file contents. The filmmaker initiates every transfer. CloudKit is outside the chosen design.

Use a free Apple account for personal development. Plan for periodic iPhone reprovisioning. Check [Apple's current Personal Team limits](https://developer.apple.com/help/account/basics/about-your-developer-account/) before shoots. Test installing over an existing build with the same app identity and back up first. Keep offline access independent of Supabase availability.

## Component boundaries

| Component | Responsibility |
| --- | --- |
| Platform views | Navigation, windows, focus, menus, document pickers and native controls |
| Shared Swift | Scene ordering, shot and take numbering, resource links, wrap status, notes and favourite queries |
| Local storage | SwiftData persistence, app-owned files, one-time initialisation, migration and recovery |
| Screenplay import | Read the Fade In archive, render formatted paragraphs, compare drafts and apply reviewed matches |
| Snapshot service | Encode and validate portable film data, stage files and implement [manual transfers](Synchronisation.md) |

Keep platform views independent of the remote schema. Write to the local store first. Test the snapshot format with local files before connecting a service. The Mac and iPhone targets compile the same shared Swift sources.

## Local storage

Slate stores a single ordered film as versioned JSON in one SwiftData record. This makes a film replacement and its rollback copy one database save. A record with zero scenes is a valid film. Initialisation runs only when the record is absent. A read failure shows an error and leaves the existing store alone.

The Mac app uses one film window. The app owns one session for the local film. Each note change validates and saves the structured film synchronously. A local generation check catches stale copies. The generation, pending flag, base revision and previous film stay on the device. The schema migration test uses a synthetic baseline because Phase 1 had no persistent store. The payload version is independent of the SwiftData schema. Schema 4 adds a journal for account binding, upload acknowledgment and recovery before Sync. CloudTransfer orchestrates both directions using LocalStore and the FilmRemote interface. SupabaseClient uses an ephemeral URLSession for authentication, database calls and file transfer. CloudControls shares the manual review screen across both platform toolbars.

The Files directory in Application Support holds immutable content named by its SHA-256 digest. Only a file ID, kind, size and digest travel in the film. Local JSON backups also include file bytes keyed by digest. Restore validates the payload, links and bytes, stages files and checks the edit generation before saving. A failed restore may leave unused files. Keep them until a cleanup policy accounts for every retained copy.

This approach suits a small film. Full-film saves and in-memory backup encoding should be profiled with the imported screenplay and scouting photos before relying on large projects.

## Shared editing

Both targets use the same scene and resource forms, shot and take editors, favourite queries and validation. The Mac workspace owns desktop selection and commands. The phone keeps its navigation stacks and bottom actions. A single film window on Mac avoids two sheets editing the same record. The app uses its bundle identifier as the Application Support subfolder. The personal identifier remains com.saketmanolkar.slate. A rehearsal build uses a separate identifier to isolate test records.

## Private initial data

[The preparation tool](../Tools/prepare_datura.py) uses PDFKit to read the reviewed 15-page DATURA layout. It writes the category rows, resource links and hashes of both files to a private index. Xcode copies the Seed folder into both apps. Devices read these bundled copies without access to the originals. See [private setup](../README.md#private-setup-on-a-fresh-checkout).

SwiftData schema 3 adds a separate screenplay history record. Its presence prevents a second automatic import, including after a backup restore. An empty project stays empty. The first import checks the template, heading order and file digests. It adds links to existing scene IDs and retains their notes and production records. The breakdown text and PDF are independent.

## Screenplay pipeline

1. [FadeIn.swift](../Shared/FadeIn.swift) reads the selected file into memory, up to 16 MiB. It checks ZIP bounds, names and the checksum for a single stored or deflated document.xml up to 8 MiB. XMLParser reads styled body paragraphs with external resolution disabled. The original archive is retained.
2. The read-only SwiftUI reader lays out paragraphs for the current screen. Scene IDs point to distinct heading paragraphs. Exact Fade In pagination is outside scope. An unlinked scene directs the user to the full screenplay in Resources.
3. [Revision.swift](../Shared/Revision.swift) preselects only a unique exact heading and styled body match with nonblank content. Repeated headings occur in DATURA. Similar headings, shared lines and adjacent matches rank suggestions. The user resolves uncertain matches and additions, with at most one new heading per existing scene.
4. Apply preserves matched scene IDs, notes, shot labels, takes and links. Screenplay position determines default scene numbers. New scenes use the heading as an initial name. Omitted scenes retain their work in the archive. Unlinked manual scenes survive an update to an existing screenplay.
5. A stale review fails before replacement. The app stores the file, validates the candidate and saves it with one previous whole-film payload. Revert exchanges those versions. This history is local and separate from backup restore history. Restoring a different film clears screenplay history.

## Open decisions

The initial targets are macOS 14 and iOS 17. Email sign-in, recovery and retention are documented in [Synchronisation](Synchronisation.md). Physical signing remains to be checked on the iPhone 13. See [Development roadmap](DevelopmentRoadmap.md).
