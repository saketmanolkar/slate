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

## Local storage in Phase 2

Slate stores a single ordered film as versioned JSON in one SwiftData record. This makes a film replacement and its rollback copy one database save. A record with zero scenes is a valid film. Initialisation runs only when the record is absent. A read failure shows an error and leaves the existing store alone.

The app shares a draft across its windows. Each note change validates and saves the structured film synchronously. A local generation check catches stale copies. The generation, pending flag, base revision and previous film stay on the device. The schema migration test uses a synthetic baseline because Phase 1 had no persistent store. The payload version is independent of the SwiftData schema.

The Files directory in Application Support holds immutable content named by its SHA-256 digest. Only a file ID, kind, size and digest travel in the film. Local JSON backups also include file bytes keyed by digest. Restore validates the payload, links and bytes, stages files and checks the edit generation before saving. A failed restore may leave unused files. Keep them until a cleanup policy accounts for every retained copy.

This approach suits a small film. Full-film saves and in-memory backup encoding should be profiled with the imported screenplay and scouting photos before relying on large projects.

## Initial data

The development inputs are the working .fadein file in the separate Documents/Datura folder and DATURA PRE PROD.pdf in the filmmaker's Downloads folder. Avoid absolute runtime paths. Prepare private app-owned copies for testing and extract the existing breakdown and resource data once. The app should never require access to the Mac's Downloads folder on iPhone.

Use a durable initialisation marker. A blank list after deliberate deletion must stay blank. A restored installation should be able to pull an existing remote snapshot without publishing fresh seed data. Keep original PDFs separate from editable breakdown records.

## Screenplay pipeline

1. Copy the selected file to staging. The inspected sample is a ZIP with document.xml and 11 Scene Heading paragraphs. Validate the archive and XML structure, limit extraction size and reject unsafe or unsupported input without changing the current film.
2. Read ordered paragraph styles and text, including action, character, dialogue, parenthetical and transition. Preserve the original file. Build an index from each mapped scene ID to its heading in the full reader. Exact Fade In pagination is outside scope.
3. Compare the candidate against the last imported source. Use heading, content and neighbours as evidence. Scenes 03 and 05 share a heading, as do 08 and 09. The sample lacks permanent IDs on its scene headings. Never match solely on heading, number or filename.
4. Show new, moved, edited, removed and uncertain scenes. Require a mapping choice for ambiguous, split or merged scenes. Protect manually added scenes and labels. Cancel leaves the old film unchanged.
5. Before applying, preserve one previous screenplay and associated project snapshot. Stage and validate new links. Apply as one recoverable change, archiving removed work. Mark local changes pending. Restore the prior state if any step fails.

## Open decisions

The initial targets are macOS 14 and iOS 17. Evaluate a compatible archive reader, and decide how manually added scenes without script anchors appear. Prototype the match review before fixing thresholds. Select sign-in and backup retention before remote integration. See [Development roadmap](DevelopmentRoadmap.md).
