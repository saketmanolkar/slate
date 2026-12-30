# Slate

**Phase 7 · Shoot rehearsal.** The Mac and iPhone 17 simulator passed the [shoot and recovery checks](Documentation/ShootRehearsal.md). Physical signing and reprovisioning remain open.

Slate saves locally on Mac and iPhone. Use the cloud with the up arrow to Upload, the down arrow to Sync and the ellipsis for Backups. The orange dot means local changes are waiting to upload.

## Transfer a film

1. Start on the device with your current work. Export a backup from each device if both have edits you want to keep.
2. Choose **Upload → New to Slate?** Create one Slate account, confirm the email and sign in. Use that same account on both devices. This login is separate from your Supabase dashboard login. Sign in once per device. Slate saves the session in that device’s Keychain and renews it when you use Upload or Sync. Sign Out on This Device leaves the other device signed in.
3. Choose **Upload Film**. This sends the full film, including the private screenplay, PDFs and photos. Wait for the revision number.
4. On the other device choose **Sync**, sign in, review the revision and choose **Replace Local Film**. Sync saves the previous film locally. Choose **Backups → Restore Before Sync** to recover it.
5. Upload after a shoot. Sync on the Mac before editing. If both devices changed, export the local copy, Sync and reapply the differences manually. [Transfer details and setup](Documentation/Synchronisation.md).

## Work through a scene on Mac

Select a scene in the sidebar and choose Script, Pre-production, Production or Post-production. The section stays selected when you move between scenes. Use the pencil to edit a scene and **Add scene** to create a manual one. An unlinked scene directs you to the full script under Resources.

In Production, add a shot and log each take. Wide windows show shots and takes side by side. In a smaller window, choose the active shot from the menu above its takes. **Shot status** updates that shot and the scene totals. All takes remain visible. Click a take to edit its filename or notes. Click its star to add it to Post-production. Wrap lists outstanding shots before confirmation. Reopen to log more takes.

Use the **Film** and **Shoot** menus for keyboard commands.

| Action | Shortcut |
| --- | --- |
| Scenes or Resources | ⌘0 or ⌘5 |
| Script, Pre-production, Production or Post-production | ⌘1 through ⌘4 |
| Previous or next scene | ⌥⌘↑ or ⌥⌘↓ |
| Add or edit a scene | ⇧⌘N or ⌘E |
| Add or edit a shot | ⌥⌘N or ⌥⌘E |
| Previous or next shot | ⌘[ or ⌘] |
| Open a new take | ⌘Return |
| Open Edit Notes in Pre-production or Post-production | ⇧⌘E |
| Add a PDF | ⇧⌘O |

Use Return to confirm a form and Escape to cancel. Edit Notes saves as you type. The Resources sidebar includes the active screenplay, documents, props, locations and casting. In Resources, choose **Screenplay → Update Screenplay** to review a new draft.

## Work through a scene on iPhone

1. Tap a scene to expand its four sections. Use **Edit scene** below the sections or **Add scene** at the bottom of the list. A manually added scene has no script link until matched in a screenplay review.
2. In **Pre-production**, open a category to edit individual items. The PDF’s free-form instructions stay together. Use **Add or link prop** or **Link prop** to search existing inventory or create a shared record. Locations work the same way. The minus button unlinks one use. Deleting a shared resource removes it from every linked scene after confirmation.
3. In **Production**, add a shot, save its suggested number or edit it, then open the shot. Tap **Add take → Log take** after each recording. Filename and notes are optional. Tap the star on a take to change the favourite, or tap the row to edit the details.
4. Mark shots **Complete** or **Reshoot**. Return to Production to check totals. **Wrap scene** lists any outstanding shots before confirmation. Reopen to resume logging.
5. In **Post-production**, check favourite takes by shot and open **Edit Notes**. Pre-production opens the same two note fields.
6. In **Resources**, edit inventory, location scouting details, photos and casting. Under Documents, add a PDF, tap its name to read it or use the ellipsis to rename or delete the local copy.

## Explore DATURA

1. Open **Scene 04 → Script** to jump to Apartment Search. Scroll in either direction to read the rest of the screenplay.
2. Open **Pre-production → Scene breakdown** for categories, props and locations. The PDF supplies breakdowns for Scenes 03–11. Scene 02 has resource links only. Scene 01 starts empty. Both platforms support editing the imported lists and notes.
3. In **Resources**, open **Documents** for the PDF or **Screenplay** for the full script. Prop Inventory and Locations list linked scenes. Casting & Crew includes unassigned roles.
4. To revise the script, use **Update Screenplay** and choose a local `.fadein` file. Reusing a filename is fine. Review each match, compare text, link changed scenes to their previous entries and mark additions as **New scene**. Check **Will be archived** before confirming **Apply**. Cancel leaves the film intact.

**Revert** restores the entire film as it was before the last screenplay change, including notes and takes. The displaced version becomes the next rollback copy. Export a backup first to keep any later work separately.

## Private setup on a fresh checkout

A checkout contains the scene index and code. To bring an existing film to a second installation, restore a private backup. To recreate the starting data, put working copies of the reviewed 11-scene Fade In file and 15-page DATURA PRE PROD PDF in `Seed/Private/`, one file of each type. Run `python3 Tools/prepare_datura.py` from the project root before building. The tool expects the reviewed page layout. Use Update Screenplay for subsequent drafts.

Git ignores the source copies and generated index. **Personal builds bundle the contents of Seed.** Keep those apps, archives and backups private. The initial import checks file digests and the original scene list before saving. It preserves existing scene IDs and notes. Without the private files, the app can still open the index and import a screenplay manually.

## Try offline editing

1. Open Scene 04 → Pre-production. Choose Edit Notes. Write in either of the two Edit Notes fields.
2. Open Post-production for the same scene and return to Edit Notes. Both sections show the same pair of notes. Other scenes have their own notes.
3. Quit and reopen Slate. Return to Scene 04 and verify the notes.
4. From the toolbar’s **Backups** menu (…), choose **Export Backup**. Keep the JSON file private and outside the app and repository. A backup contains the film and any attached files in an unencrypted format.
5. **Restore Backup** replaces the whole local film after confirmation. **Restore Previous Copy** switches back to the one copy saved just before the last restore. Export first if you need longer history. Backup operations stay local.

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
xcrun swiftc Shared/{Workspace,Film,FilmEditing,LocalStore,FadeIn,Revision,FilmSession,SlateStyle,ScreenplayView,FilmResources}.swift Tests/StorageChecks.swift -o .build/storage-checks
.build/storage-checks
python3 Tests/run_import_checks.py
```

## Persistent sign-in verification

The Mac and iPhone 17 simulator each signed in once with a disposable account. Both retained their Keychain sessions across offline launches and renewed them online without the password. Signing out on the simulator left the Mac able to renew its session. Both devices cleared their own Keychain entries on sign-out. Physical iPhone testing remains open.

## Phase 7 verification · 30 December 2026

A separate Mac test build prepared a synthetic film. An iPhone 17 simulator downloaded it, logged four takes offline, kept the pending edits across relaunch and an in-place reinstall and uploaded revision 2. The Mac recovered the same shot groups, favourites, notes, shared links and three attachments. A clean offline restore and a separate clean cloud Sync both reproduced the same film. The arm64 iPhone build compiled without signing. See [the full test and remaining device steps](Documentation/ShootRehearsal.md).

## Phase 6 verification · 30 December 2026

Both Xcode targets built. The Mac Upload form and iPhone 17 simulator Sync form opened. After migration, both stored film payloads, pending flags, generations and file hashes matched their respective pre-upgrade backups. Personal signup and a physical iPhone rehearsal remain outstanding.

Two isolated Swift clients used the hosted project with a disposable account and a synthetic film. They signed in separately, transferred an attachment, sent an edit back, rejected a stale upload and restored the prior film after reopening the store. The test account, snapshot and object were removed. No personal film was uploaded. Tests/HostedChecks.swift requires an empty disposable account with an @example.invalid address in SLATE_TEST_EMAIL and its password on standard input. Run it only with dedicated test credentials and retire the fixture afterward.

For repeatable checks, run the following from the project root. The SQL checks require PostgreSQL tools on PATH and create a temporary local cluster with TCP disabled.

```sh
mkdir -p .build
xcrun swiftc Shared/{Workspace,Film,LocalStore,FadeIn,Revision,CloudTransfer,SessionKeychain,SupabaseClient}.swift Tests/TransferChecks.swift -o .build/transfer-checks && .build/transfer-checks
python3 Tests/check_sync_sql.py
```

Temporary stores cover divergent changes, attachment reuse, invalid bytes, interrupted uploads, a lost acknowledgment after relaunch, changes during transfer, wrong accounts and recovery. PostgreSQL checks cover two owners, missing files, simultaneous writers and idempotent retry. The hosted database also rejected an anonymous read and passed isolation checks using synthetic identities.

## Phase 5 verification · 30 December 2026

The personal Mac app, Mac rehearsal app and iPhone simulator target built with Xcode. Navigation, storage, backup, import and migration checks passed. The iPhone build was compiled after moving the editors into Shared. This phase’s interactive work was on macOS.

- In a separate rehearsal store at 1100 points, Scene 04 accepted a shot and two takes. The second was starred with a test filename and note. Flagging the shot for reshoot kept both takes visible and named the outstanding shot at wrap. After marking it complete and wrapping, only the favourite appeared in Post-production. Removing the duffel link from 04 preserved its use in 07. Reopening retained the takes and suggested 04B.
- A temporary copy used an 810-point initial window width and a distinct window ID. On relaunch the saved shots, star, filename and note were present. Both the shot menu and keyboard commands switched shots. The third take went under 04B. A note entered through Post-production appeared in Pre-production. The Add Document command opened the PDF picker and cancelling preserved the film. The scene wrapped with three takes and no outstanding shots.
- The personal store and both attachment digests passed integrity checks. The rehearsal data remained isolated. Native photo imports, bulk resource editing, VoiceOver and device-to-device transfers were outside this rehearsal.

## Phase 4 verification · 30 December 2026

Both Xcode schemes built. The shared navigation, storage and import checks passed. The temporary storage test exercised scene insertion, duplicate rejection, resource linking, attachment backup, a reshoot, wrap and reopen. It verified that take details and favourites survived reopening the store.

On the iPhone 17 simulator running iOS 27.3, a separate rehearsal installation created shot 04A, logged two takes, starred the second, entered a test filename, marked the shot complete and wrapped Scene 04. Production showed two takes and no outstanding shots. Post-production showed just Take 2 under 04A with the correct filename. Removing the duffel link from Scene 04 preserved Scene 07’s link. Dark mode with extra-extra-extra-large text was checked on the favourite list. The normal installation retained both prop links and no rehearsal shots. The disposable app was removed and the original appearance and text size restored.

Physical iPhone installation was deferred by choice. Full native PDF, photo, backup and draft picker round trips, extended keyboard handling, repeated app switching and VoiceOver remain manual checks.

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
