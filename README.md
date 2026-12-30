# Slate

**Phase 3 is complete.** The personal builds include the DATURA screenplay, nine scene breakdowns and the pre-production PDF. Everything stays local. Production controls, resource editing and Supabase transfers are still ahead.

## Explore DATURA

1. Open **Scene 04 → Script** to jump to Apartment Search. Scroll in either direction to read the rest of the screenplay.
2. Open **Pre-production → Scene breakdown** for categories, props and locations. The PDF supplies breakdowns for Scenes 03–11. Scene 02 has resource links only. Scene 01 starts empty. Notes are editable. The imported lists are read-only in this phase.
3. In **Resources**, open **Documents** for the PDF or **Screenplay** for the full script. Prop Inventory and Locations list linked scenes. Casting & Crew includes unassigned roles.
4. To revise the script, use **Update Screenplay** and choose a local `.fadein` file. Reusing a filename is fine. Review each match, compare text, link changed scenes to their previous entries and mark additions as **New scene**. Check **Will be archived** before confirming **Apply**. Cancel leaves the film intact.

**Revert** restores the entire film as it was before the last screenplay change, including notes and takes. The displaced version becomes the next rollback copy. Export a backup first to keep any later work separately.

## Private setup on a fresh checkout

A checkout contains the scene index and code. To bring an existing film to a second installation, restore a private backup. To recreate the starting data, put working copies of the reviewed 11-scene Fade In file and 15-page DATURA PRE PROD PDF in `Seed/Private/`, one file of each type. Run `python3 Tools/prepare_datura.py` from the project root before building. The tool expects the reviewed page layout. Use Update Screenplay for subsequent drafts.

Git ignores the source copies and generated index. **Personal builds bundle the contents of Seed.** Keep those apps, archives and backups private. The initial import checks file digests and the original scene list before saving. It preserves existing scene IDs and notes. Without the private files, the app can still open the index and import a screenplay manually.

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
xcrun swiftc Shared/{Workspace,Film,LocalStore,FadeIn,Revision,FilmSession,SlateStyle,ScreenplayView,FilmResources}.swift Tests/StorageChecks.swift -o .build/storage-checks
.build/storage-checks
python3 Tests/run_import_checks.py
```

## Phase 3 verification · 30 December 2026

Both Xcode 27.3 schemes built. The Mac and iPhone 17 simulator stores retained the Phase 2 scene IDs and notes. Checks compared all 256 script paragraphs and styles, 11 scene links and both file digests with the local originals. The imported film has nine breakdowns, 14 inventory entries, 18 locations and seven casting rows. On Mac, Scene 04 and Scene 11 opened different parts of the reader. Scene 04’s breakdown expanded and the PDF opened from Documents.

The navigation and storage suites passed again. The import suite uses temporary films to exercise invalid input, ambiguous headings, a same-filename revision, insertion, movement, dialogue changes, renumbering, archiving, reinstatement, stale reviews and whole-film rollback after relaunch. It checks the private DATURA migration and backup round trip when the index is available. Applying a revision through the native file picker and testing on a physical iPhone remain pending.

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
