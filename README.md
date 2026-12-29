# Slate

**Phase 2 is complete.** Slate saves scene notes on this device. The 11 DATURA scenes are a one-time starting index. Screenplay import, populated breakdowns, production controls and remote sync are still ahead.

## Try offline editing

1. Open Scene 04 → Pre-production. Write in either of the two Edit Notes fields.
2. Open Post-production for the same scene. Both sections show the same pair of notes. Other scenes have their own notes.
3. Quit and reopen Slate. Return to Scene 04 and verify the notes.
4. From the toolbar’s **Backups** menu (…), choose **Export Backup**. Keep the JSON file private and outside the app and repository. A backup contains the film and any attached files in an unencrypted format.
5. **Restore Backup** replaces the whole local film after confirmation. **Restore Previous Copy** switches back to the one copy saved just before the last restore. Export first if you need longer history. No data travels to Supabase.

If a save fails, leave Slate open. Retry the save or use **Export Unsaved Draft** to preserve a separate copy before quitting.

## Run with Xcode

Open Slate.xcodeproj and choose Slate-Mac with My Mac, or Slate-iPhone with an installed iPhone simulator. Press Run. For a physical iPhone, select the personal development team in Signing & Capabilities. The proposed identifier is com.saketmanolkar.slate. Verify its availability before installing. The initial deployment targets are macOS 14 and iOS 17.

Run these commands from the Slate directory once full Xcode and the iOS platform are installed.

```sh
xcodebuild -project Slate.xcodeproj -scheme Slate-Mac -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/XcodeMac build
xcodebuild -project Slate.xcodeproj -scheme Slate-iPhone -destination 'generic/platform=iOS Simulator' -derivedDataPath .build/XcodePhone build
mkdir -p .build
xcrun swiftc Shared/Workspace.swift Shared/Film.swift Tests/WorkspaceChecks.swift -o .build/xcode-checks
.build/xcode-checks
xcrun swiftc Shared/Workspace.swift Shared/Film.swift Shared/LocalStore.swift Shared/FilmSession.swift Shared/SlateStyle.swift Tests/StorageChecks.swift -o .build/storage-checks
.build/storage-checks
```

## Phase 2 verification · 29 December 2026

Both targets built with Xcode 27.3. The Mac app and iPhone 17 simulator displayed the saved scene list, Backups control and both Edit Notes fields. The storage tests use disposable Mac stores and synthetic files. They exercise the same bindings as the apps. The native file pickers and a physical iPhone still need end-to-end testing.

- A second process read both notes saved by the first. A stale save retained the draft for export and preserved the newer disk copy.
- An exported film restored into a separate store with matching IDs, shot and take order, starred takes, linked resources, archived scenes and identical attachment bytes. Switching to the previous copy worked after reopening.
- The checks rejected bad links, duplicate IDs, broken numbering, unsupported versions, damaged data and missing files. A blocked file write left the old film active. A deliberately emptied film stayed empty.
- The SwiftData migration test opened a minimal baseline store, retained the film and files, saved another edit and reopened the result.

## Phase 1 verification · 29 December 2026

Both schemes built with Xcode 27.3 (27C47) on an Apple silicon Mac running macOS 27.3. The shared navigation checks passed for 11 distinct scenes, four scene sections and five resource categories.

- **Mac** — Slate launched locally. Scene 04 opened Production. Switching to Resources and back preserved the selected scene.
- **iPhone 17 simulator** — Slate launched on iOS 27.3 (24C64). The DATURA list showed all 11 scenes. Expanding Scene 04 showed Script, Pre-production, Production and Post-production. Production opened under Apartment Search. Back kept the scene expanded. Resources listed Screenplay, Documents, Prop Inventory, Locations and Casting & Crew. Returning to Scenes worked.

Physical iPhone signing, installation and testing remain pending.

See [the roadmap](Documentation/DevelopmentRoadmap.md) and [project guide](AGENTS.md).
