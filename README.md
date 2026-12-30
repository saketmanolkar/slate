# Slate

Slate is a native Mac and iPhone app for one filmmaker taking **DATURA** from a screenplay through a shoot and into the edit. **Slate** is the app name (original working name Film Buddy). **DATURA** is the film. Both apps share Swift models and editing rules, save locally with SwiftData and exchange a film through manual Supabase **Upload** and **Sync**.

## Start here after the break

**Handoff · 30 December 2026.** Phases 1–7 are implemented. The last app change was `d70d2a4`. The Mac and iPhone 17 simulator completed the two-way rehearsal. The physical iPhone 13 still needs installation and testing. **Phase 8 starts with Saket choosing the first cosmetic change or small addition.** No specific redesign or feature list has been agreed.

1. Open [the private Slate repo](https://github.com/saketmanolkar/slate) locally in `~/Desktop/College & Projects/Projects/Slate`. The project moved out of `Documents/Datura`. Work in the directory containing `Slate.xcodeproj`. Check `git rev-parse --show-toplevel`, `git status -sb` and `git log -5 --oneline` before editing. Open that folder in your editor or run Codex there.
2. Read [what remains](#remaining-work) and [the roadmap](Documentation/DevelopmentRoadmap.md). Ask **“Which screen or small change should we tackle first?”** Work one change at a time. Keep the light and dark native interfaces minimal, preserve the orange burst and check both platforms when changing shared controls.
3. **Protect both existing installations.** Open the Mac and simulator offline first. Check the scene list, notes and any orange pending indicator. Export a private backup from each store with unique work before a replacement, reset, reinstall or migration. Do not run rehearsal scripts against the personal account.
4. When online, open the cloud controls and compare the local revision, pending edits, remote revision, source and date. Stop before replacing anything. If the project slept during the break, use [the recovery steps](#if-supabase-is-paused-full-or-unavailable). A matching revision alone does not rule out local edits.
5. Use [the Xcode commands](#run-with-xcode) and iPhone 17 simulator for routine work. Keep the personal database and original film files separate from test fixtures. Record new verification results and any remaining device work here and in the roadmap.

### Last known personal film

| Checkpoint | Evidence |
| --- | --- |
| First sign-in | One email-confirmed Slate account. The Mac and simulator used the same login. No new account is needed. |
| Mac → simulator | The Mac uploaded DATURA as revision 1. The iPhone 17 simulator downloaded revision 1 and reported up to date. |
| Simulator → Mac | A test note entered in Scene 01 Pre-production on the simulator appeared on the Mac. Check whether that note is still wanted before removing it. |
| Hosted project at handoff | Healthy in Mumbai. One confirmed account, one film at **revision 2**, source **iPhone** (the simulator), 11 scenes and two file references. The stored payload matched its checksum. The private bucket contained two objects. This check did not download the original attachments. |

These are dated observations. Recheck both devices on return. The four takes in the [shoot rehearsal](Documentation/ShootRehearsal.md) belonged to a disposable film. They are not evidence that DATURA has been shot.

**Quick links** · [Feature guide](#implemented-features) · [Mac controls](#work-through-a-scene-on-mac) · [iPhone controls](#work-through-a-scene-on-iphone) · [Transfers](#transfer-a-film) · [Supabase setup](#supabase-setup) · [Backups](#backups-and-recovery) · [Developer guide](#developer-guide) · [Test history](#verification-history)

## Implemented features

### Scenes and navigation

The app opens to the film’s **Scenes** list. Each entry shows its number, name and setting. Progress bars were deliberately left out. The second workspace, **Resources**, collects items used across the film. The Mac uses a sidebar and detail workspace. On iPhone, tap a scene to expand its four destinations in place.

- **Add scene** requires a unique active scene number and a name. Setting is optional. New entries are inserted in scene-number order. The scene editor can change these fields while keeping the scene’s existing work.
- A stable internal ID links the scene to its notes, breakdown, shots and takes. A separate script link identifies where to scroll. Manually added scenes can be matched during the next screenplay review.
- **Edit scene → Delete** removes that scene and its notes, breakdown, shots and takes after confirmation. The screenplay and shared resources stay in the film. This differs from archiving an omitted scene during draft review.
- The initial index has 11 scenes in order. **01** Black Void, **02** Streetlamp, **03** Apartment Hallway, **04** Apartment Search, **05** Elevator, **06** Moped Departure, **07** Motorcycle Accident, **08** Hospital Callback, **09** Crossroads, **10** Abandoned Building and **11** Hostage Reveal.
- The reviewed private import added 256 screenplay paragraphs, 11 scene links, nine breakdowns, 14 inventory entries, 18 locations and seven casting entries. Scene 01 started with no breakdown. Scene 02 had resource links only. Scenes 03–11 had breakdowns. Those are starting counts, not limits on later edits.

### Script and screenplay updates

Choose **Scene 04 → Script** to open the full screenplay at Apartment Search. Scroll in either direction to read the surrounding scenes. A scene without an anchor directs you to **Resources → Screenplay**. The reader uses the imported Fade In text and paragraph styles. Write the next draft in Fade In.

1. Export an independent film backup before changing drafts. In **Resources → Screenplay**, choose **Import Screenplay** for the first script or **Update Screenplay** for a replacement. Select the local `.fadein` file. Reusing the same filename works.
2. In **Review screenplay**, only unique exact matches are preselected. Use **Compare scene text** to check the prior and incoming text. Match moved, renamed or renumbered scenes to their existing entries to keep their breakdowns, notes, shots and takes. Each old scene can be selected once.
3. Choose **New scene** for a genuinely new heading. Review **Will be archived** for omitted scenes. Archived scenes keep their work and can be matched again later. Cancel leaves the current film intact.
4. Confirm **Apply** to update the active screenplay and scene list. Slate keeps one active screenplay. Later changes to the file in Fade In require another review. Use **Upload** separately when the revision is ready for the other device.
5. **Revert** swaps back to the entire film saved before the last script change. This includes the previous notes and takes. The displaced film becomes the next rollback copy. Export any later work you want to keep first.

### Pre-production

**Edit Notes** opens two stacked free-form fields, **Pre-production** and **Post-production**. Both are saved as you type and belong to the selected scene. Opening Edit Notes from Post-production shows the same pair. Use the upper field for planning and the lower one for reminders to the editor. Take-specific notes live on each take.

**Scene breakdown** opens the editable categories imported from the reviewed DATURA PRE PROD PDF. Depending on the source scene, these include setting, complexity, cast, extras, location, props, vehicles, costumes, makeup, set dressing, sound, special equipment, stunts / safety, continuity, post-production and permissions. Free-form instructions stay together so their meaning survives import.

- Expand a category to see its items. Add, edit or delete individual text items. Add a category or use **Edit category** to rename or remove it. Removing a category removes its items from that scene and leaves shared resources available.
- Search for an existing prop or location to link, or create one from the scene. The shared entry appears in Resources. The minus control removes that scene’s link after confirmation. Separate text notes can sit alongside the shared references.
- The breakdown is a working copy. Changes stay in Slate. The original PDF remains available in Documents. Adding a different PDF does not regenerate a breakdown.
- Build the shot list in **Production** as you decide coverage on set. A storyboard or preplanned shot list is optional.

### Production

The hierarchy is **film → scene → shot → take**. A shot describes the setup. A take is one recorded attempt at that shot. Slate records the log manually and leaves the actual footage on your camera or drive.

1. Select **Add shot** when you decide on a setup. Slate suggests the first unused suffix for the scene, such as **04A**, then **04B**. Edit the number if needed. It must be unique in the scene. A description is optional.
2. Select the shot. After recording, choose **Add take → Log take**. Each shot starts at Take 1 and assigns the next number automatically. You can save immediately or add a **Favourite** star, **Video filename** and **Notes**. More than one take can be starred.
3. Open a take to correct the filename or notes. Toggle its star directly in the list. Deleting a take removes its log and notes. Other take numbers stay intact, and the counter keeps advancing. **Edit shot → Delete** removes the shot with all its takes after confirmation. Neither operation deletes video files.
4. Set **Shot status** on the selected shot. The control changes that shot’s status. The same shot and takes stay visible when you switch it. A favourite or a particular take count never decides completion for you.

| Shot status | Meaning | Counts as outstanding at wrap? |
| --- | --- | --- |
| Open | Default for a new shot. You still need to decide whether coverage is sufficient. | Yes |
| Complete | You are satisfied with the coverage. | No |
| Reshoot | You want another attempt, even if you have already starred a take. | Yes |

Review shot and take counts, open shots and reshoots before leaving the location. **Wrap scene** names outstanding shots and lets you decide whether to wrap anyway. It preserves their statuses and can also wrap a scene with no shots. **Reopen** allows new shots and takes again without losing prior work. Slate can flag only the coverage you entered.

**Example for Scene 04.** Log two takes under 04A, star Take 2 and mark 04A Complete. Log one take under 04B and mark it Reshoot. The scene now has two shots and three takes. Wrap calls out 04B. Post-production shows only 04A Take 2. When you return, reopen if needed, log another take under 04B and decide whether to mark it Complete.

### Post-production

- **Edit Notes** brings the planning notes and edit reminders together for that scene.
- **Favourite takes** displays the count and groups starred takes under their shot number and description. Each row includes the take number, filename and notes when present. The text can be selected for use during the edit.
- Return to Production to update the source take or remove a star. The review list reflects those changes. Shots with no favourites are omitted. This phase is limited to notes and selects. Video editing happens outside Slate.

### Resources

| Section | What you can do |
| --- | --- |
| Screenplay | Read the entire active script, import or review a new `.fadein` draft and revert the last change. |
| Documents | Keep a flat list of PDFs, including DATURA PRE PROD. Choose **Add document**, select a readable unlocked PDF, open it by name or use **…** to rename or delete its copy in Slate. |
| Prop Inventory | Search by name. Add or edit a shared name, optional non-negative quantity, status, notes and linked scenes. Status choices are **Pending**, **Arranged** and **Acquired**. |
| Locations | Search by name or address. Store a location name, actual street or address, full map URL, status, notes, scouting photos and linked scenes. Use **Open map**, add photos or confirm removal of a reference photo. Status choices are **Pending**, **Shortlisted** and **Confirmed**. |
| Casting & Crew | Search by character or person. Add, edit or remove an entry with character, requirement and assigned person. Leave the person blank for an unfilled role. This is a film-wide list. |

**Shared links.** Create a prop in Scene 04, then link the existing entry to Scene 07. Both scenes reference the same inventory record. Editing it updates both views. The Resources editor can also toggle linked scenes. Prop and location lists display status and linked scene numbers, including archived references. Duplicate names are rejected so you can reuse the existing record.

**Unlink** removes just one use. **Delete** on the shared resource removes the record and all of its scene links after confirmation. Removing the Scene 04 link while retaining Scene 07 was tested on both platforms.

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

## Transfer a film

**↑ Upload sends this device’s film. ↓ Sync brings the cloud film onto this device.** They are separate, manual operations. The orange dot marks local changes awaiting upload. Opening Slate, reconnecting to Wi-Fi or signing in does not publish or replace the film.

| When | What to do |
| --- | --- |
| Before a shoot | Finish edits on the Mac. Upload there and wait for the accepted revision. On iPhone, Sync, review the source and date, then confirm **Replace Local Film** if the cloud copy is the one you want. Check that the script and attachments open before leaving. |
| On set | Work offline. Log shots and takes, star selects, record notes and wrap when ready. Keep the phone’s unsent work intact. |
| Back online | On iPhone, choose **Upload → Upload Film**. Wait for the revision to advance. On Mac, choose **Sync**, compare the revision and confirm replacement. Review favourites and notes in Post-production. |
| Same revision | No new download is needed. If this device has pending changes, Upload is the action that shares them. |
| Both devices changed | A stale Upload is blocked. Close to keep the local work or use **Export Local Backup** before replacing it. Preserve both versions, Sync the newer cloud film, reapply the other changes manually and Upload once reviewed. There is no automatic merge. |

**If you add one take**, Upload sends the complete structured film record, including that take. Existing identical attachment bytes are reused. **If you delete a shot**, Upload again on the device that deleted it. Sync on the other device and the shot and its takes disappear there too. Deleting something and pressing only Sync does not publish the deletion. A revision is a transfer number, separate from a screenplay draft.

## Supabase setup

The personal backend is the [Slate project dashboard](https://supabase.com/dashboard/project/tzwogzpncigxkopouvzd) in the Slate organization, Free plan, Mumbai (`ap-south-1`). Project reference `tzwogzpncigxkopouvzd`. Both apps use this same project. SwiftData handles local persistence. Supabase Auth, Postgres and private Storage handle transfers. CloudKit and background sync are outside this implementation.

### Account and sign-in

- The personal account already exists. On a new device open Upload or Sync, choose **I Have an Account** if shown and sign in with the same email and password. Review the existing cloud copy before the first Sync. The Supabase dashboard account and its administrative connector are separate from the Slate app login.
- On a truly new backend, create the account once via **New to Slate? → Create Account**. Confirm the email, then sign in on each device. Both fields must be filled for the button to enable. The shared form has visible inputs, focus handling and a separate sign-in mode.
- The first confirmation opened `localhost:3000` and a repeated link showed `otp_expired`. The account was confirmed and subsequent sign-in and transfers succeeded. For a repeat incident, check confirmation status and try signing in first. Review [Auth redirects](https://supabase.com/docs/guides/auth/redirect-urls) if confirmation is still needed. Keep confirmation URLs private.
- [SessionKeychain.swift](Shared/SessionKeychain.swift) keeps each device’s session apart from the film and backups. The password is not saved by Slate. Upload and Sync restore the session and renew expiring tokens. Concurrent requests share a renewal. A network failure leaves the saved session available for retry. Sign in again if Supabase revoked the session.
- **Sign Out on This Device** clears that device’s login and attempts to revoke only that session. An offline sign-out clears the local credentials. The other device stays signed in and the local film stays on disk. This login controls cloud access. It does not lock the local workspace.

### How the backend stores the film

| Component | Implementation |
| --- | --- |
| Local store | SwiftData schema 4, version 1 film payload, stable UUIDs and separate local attachments. A generation tracks edits made while a transfer is in flight. |
| Database | `slate_private.films` has one current row per authenticated owner. It stores revision, snapshot UUID, source device, server timestamp, SHA-256 checksum and the complete JSON payload as text. There is no per-shot table or server history of earlier films. |
| Files | Private `slate-files` bucket with a 50,000,000-byte per-file limit. Screenplay, PDFs and scouting photos use immutable `<owner UUID>/<SHA-256>` object names. The film manifest references the objects. Video filenames are text only. |
| Access | The client uses a publishable key and the signed-in session. Row-level security limits access to the owner. The three public RPCs run as security invoker. Anonymous execution is denied. The app can insert and read its own files. |
| Read | `slate_head()` checks the current revision and metadata. `slate_read(p_revision)` requests that version. Sync verifies format, links, file sizes and hashes before switching the local film. |
| Write | `slate_publish(p_base, p_snapshot, p_device, p_checksum, p_payload)` checks the base revision, payload checksum and referenced objects in a transaction. A stale writer cannot silently overwrite a newer version. |

Slate stages new files before publishing. A local record of the attempted snapshot lets it recognize an accepted Upload after a lost response. Edits made during an Upload stay pending. A failed download or invalid film must leave the last good local copy available. See [the full transfer contract](Documentation/Synchronisation.md).

### Configure a fresh build

The existing checkout has a Git-ignored `Seed/Private/Cloud.json`. For a fresh checkout, recreate it locally using the intended project’s [publishable key](https://supabase.com/docs/guides/api/api-keys). Replace the placeholder below. Both targets bundle this file at build time. Rebuild each app after changing it.

```json
{"ref":"tzwogzpncigxkopouvzd","publishableKey":"<paste the publishable key locally>"}
```

Keep credentials, personal exports, private source files and built app bundles out of Git. Never put a service-role key, secret key, database password or login token into the app. A Git checkout alone cannot restore the latest DATURA work.

### If Supabase is paused, full or unavailable

1. **Protect the local film first.** Keep the apps installed. You can edit offline. Export any unique local work independently. Check the dashboard before changing configuration or making a new account.
2. **Paused after the break.** Free projects with low activity over seven days can pause. Open the [existing project](https://supabase.com/dashboard/project/tzwogzpncigxkopouvzd), choose **Resume project** and confirm. The [pause policy](https://supabase.com/docs/guides/platform/free-project-pausing) currently allows restoration for up to one year after pausing. Once healthy, check the revision before transferring. Resume preserves the existing data and configuration.
3. **Quota reached.** Check which quota was reached. At handoff the [Free plan](https://supabase.com/pricing) listed two active projects, 500 MB of database space per project and 1 GB of file storage. Recheck current limits. Old or interrupted uploads may leave private files behind even though only one film row is current. Verify references and backups before considering cleanup. A second project does not expand or automatically take over the first.
4. **Project healthy but transfers fail.** Check connectivity, the bundled configuration and the signed-in owner. Retry saved sign-in or sign in again if required. Do not clear an installation to troubleshoot a login problem.

### Moving to a replacement project

Use this only when a replacement is actually necessary. This is a recovery plan. The live project has not been migrated to a second backend.

1. Preserve both old installations. Export each distinct film, confirm a clean offline restore including attachments and decide which version to carry forward. Reconcile divergent work before publishing.
2. Create a clean project within the available plan limits. Apply [001 · schema, bucket and RPCs](supabase/migrations/202612300001_slate_sync.sql), then [002 · security invoker and owner policies](supabase/migrations/202612300002_slate_invoker.sql). These migrations are already applied on the original project. Keep `slate_private` out of the exposed API schemas.
3. Configure email/password sign-in, confirmation and the intended redirect. Update the local project reference and publishable key, then rebuild isolated test installations. Create and confirm one account on the new backend and sign in on both.
4. **Use fresh local stores for the new backend.** Transfer history is tied to the project reference and owner UUID. Reusing an email does not preserve the old identity. Changing the URL or restoring a backup into a previously bound store alone cannot switch that binding.
5. Restore the verified portable export into the first fresh store. Upload to the empty project. Sync into a second clean store. Compare scene IDs, notes, shot and take counts, favourites, resource links, script, PDFs and photos. Keep the old installations and backups until the replacement has passed this check.

## Backups and recovery

Use the **…** menu for Backups. A portable JSON export contains the film and its attachment bytes **unencrypted**. Save dated copies outside the repository and the app’s data folder, in a protected location. Sessions, passwords and local paths are excluded. Test a restore on a separate installation before relying on it.

| What happened | Recovery action |
| --- | --- |
| Need an independent archive | **Export Backup**. Keep more than one dated export, especially before travel, a draft change, a reinstall or a cloud replacement. |
| Want to load a saved JSON export | **Restore Backup** validates the export and replaces the full local film after confirmation. **Restore Previous Copy** switches back to the single copy held before that restore. |
| Replaced the wrong film during Sync | **Restore Before Sync** recovers the local film saved just before the last replacement. It becomes pending local work. |
| Applied the wrong screenplay | **Resources → Screenplay → Revert** uses the separate whole-film screenplay rollback. |
| Local save failed | Leave Slate open. Retry or use **Export Unsaved Draft** before quitting. |
| Lost a device | Recover the last uploaded film on a fresh installation with the same account, or restore a separate export. Changes that never left the lost device cannot be recovered from Supabase. |

Local recovery actions do not publish anything. Review the restored film before uploading it. Each recovery slot is limited. Only separately saved exports provide a longer history.

## Remaining work

### Phase 8 and device checks

- [ ] **Agree on the first change with Saket.** Cosmetic refinements and a few additions are wanted. The screens, fields and behaviour are still open. Keep the approved minimal visual direction and test each change on the relevant platforms.
- [ ] Check the revised account form on iPhone at small widths, with the keyboard up and with larger text. The shared form built on both platforms. Mac input was checked, and the simulator signed in successfully. A full visual pass on the revised iPhone signup screen remains open.
- [ ] Walk through native file pickers end to end on both platforms with copies. Cover a new Fade In draft, PDF import and rename, location photo addition and removal, backup export, restore and cancellation. Verify attachments again after relaunch. Check repeated app switching, keyboard behaviour, dark/light appearance, large text and VoiceOver across the main workflows.
- [ ] **Test the physical iPhone 13.** Confirm iOS 17 or later, pair and trust the Mac, enable Developer Mode if requested and select automatic signing with the free Apple Personal Team in Xcode. Keep the signing team and bundle identifier consistent. The unsigned device build compiled. No physical install, trust, data-retention or renewal test has passed yet.
- [ ] On the phone, rehearse an offline take, favourite, note and attachment in an isolated test installation. Check them after relaunch, installing over the existing app and renewing the profile. Apple lists a [seven-day Personal Team provisioning period](https://developer.apple.com/support/compare-memberships/). Export first, avoid deleting the app to renew signing and verify retention each time. Complete a phone → Mac transfer and compare the actual contents. Follow [the physical device checklist](Documentation/ShootRehearsal.md#remaining-physical-iphone-13-check).

### Backend and maintenance follow-up

- [ ] At handoff, new signups were enabled and automatic email confirmation was off. With the personal account confirmed, decide whether to disable **Allow new users to sign up** for this single-owner project. Existing users can still sign in under [Supabase Auth settings](https://supabase.com/docs/guides/auth/general-configuration). Plan separate temporary credentials for future hosted rehearsals.
- [ ] Replace the localhost confirmation redirect with an appropriate verified destination if revisiting signup. Decide how password recovery should return to the app and test both platforms. The Supabase security advisor also flagged disabled leaked-password protection. Review availability on the chosen plan.
- [ ] Decide how long to keep unused private file objects and old exports. Before cleanup, verify current references and independent restores. No automatic pruning policy has been chosen.
- [ ] Before relying on Slate for a real shoot, repeat the recovery checks with representative files and limited connectivity. Document the tested build, device OS, backup location and transfer result without committing private data.

## Developer guide

| Work area | Where to start |
| --- | --- |
| Brief and design | [Product requirements](Documentation/ProductRequirements.md), [design system](Documentation/DesignSystem.md), [working agreement](AGENTS.md) |
| Structure and decisions | [Architecture](Documentation/Architecture.md), [data models](Documentation/DataModels.md), [phase roadmap](Documentation/DevelopmentRoadmap.md) |
| App shell and UI | [Shared entry point](Shared/SlateApp.swift), [style](Shared/SlateStyle.swift), [Mac workspace and commands](Mac), [iPhone workspace](iPhone) |
| Film and editing | [Scene index](Shared/Workspace.swift), [film model](Shared/Film.swift), [editing rules](Shared/FilmEditing.swift), [session](Shared/FilmSession.swift) |
| Scene features | [Breakdown](Shared/SceneBreakdown.swift), [editors and notes](Shared/Editors.swift), [shot and take editors](Shared/ShootEditors.swift), [Mac production](Mac/MacProduction.swift), [iPhone production](iPhone/PhoneProduction.swift) |
| Script and resources | [Fade In reader](Shared/FadeIn.swift), [revision matching](Shared/Revision.swift), [screenplay review](Shared/ScreenplayView.swift), [resource library](Shared/ResourceLibrary.swift), [PDF reader](Shared/FilmResources.swift) |
| Persistence and cloud | [Store and migrations](Shared/LocalStore.swift), [backups](Shared/BackupMenu.swift), [transfer logic](Shared/CloudTransfer.swift), [cloud forms](Shared/CloudControls.swift), [Supabase client](Shared/SupabaseClient.swift), [SQL](supabase/migrations) |
| Verification | [Test sources](Tests), [shoot rehearsal instructions](Documentation/ShootRehearsal.md), [transfer and conflict checks](Documentation/Synchronisation.md) |

### Implementation history

| Phase | Last relevant commit | Delivered |
| --- | --- | --- |
| 1 · Foundation | `1955e88`, `53e69a6` | Independent repo, native Xcode targets, shared Swift navigation and the initial scene index. |
| 2 · Local persistence | `88a1bb2` | SwiftData, offline editing, autosaved notes, validation, migrations, portable exports and recovery. |
| 3 · DATURA | `db14024` | Private import, scene-linked script reader, pre-production material, draft matching, archiving and rollback. |
| 4 · iPhone | `42085f8` | In-place navigation, breakdowns, resource editors, manual shoot log, wrap and favourite review. |
| 5 · Mac | `c148aff` | Desktop workspace, adaptable production layout, shared editors, keyboard and menu commands. |
| 6 · Supabase | `58dcc35` | Manual two-way transfers, owner isolation, revision conflicts and pre-sync recovery. |
| 7 · Shoot rehearsal | `f7eab35` | Offline shoot simulation, install-over check and independent backup and cloud restores. |
| After rehearsal | `9314fd8`, `d70d2a4` | Per-device Keychain sessions, automatic token renewal and clearer email/password inputs. |

## Private setup on a fresh checkout

A checkout contains the scene index and code. For the current film, configure [cloud access](#configure-a-fresh-build) and Sync into a clean installation or restore a verified private export. To recreate the starting data, put working copies of the reviewed 11-scene Fade In file and 15-page DATURA PRE PROD PDF in `Seed/Private/`, one file of each type. Run [the preparation tool](Tools/prepare_datura.py) with `python3 Tools/prepare_datura.py` from the project root before building. The tool expects the reviewed page layout. Use Update Screenplay for subsequent drafts.

Git ignores the source copies and generated index. **Personal builds bundle the contents of Seed.** Keep those apps, archives and backups private. The initial import checks file digests and the original scene list before saving. It preserves existing scene IDs and notes. Without the private files, the app can still open the index and import a screenplay manually.

## Try offline editing

1. Open Scene 04 → Pre-production. Choose Edit Notes. Write in either of the two Edit Notes fields.
2. Open Post-production for the same scene and return to Edit Notes. Both sections show the same pair of notes. Other scenes have their own notes.
3. Quit and reopen Slate. Return to Scene 04 and verify the notes.
4. In a disposable test store, verify a [backup round trip](#backups-and-recovery) and reopen the recovered film offline.

## Run with Xcode

Open Slate.xcodeproj and choose Slate-Mac with My Mac, or Slate-iPhone with an installed iPhone simulator. Press Run. For a physical iPhone, select the personal development team in Signing & Capabilities. Both targets use `com.saketmanolkar.slate`. Verify that the team can sign it before installing. The deployment targets are macOS 14 and iOS 17.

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

## Verification history

These are results from each phase at the time it ran. Use [the current checklist](#remaining-work) for work still outstanding.

### Persistent sign-in verification

The Mac and iPhone 17 simulator each signed in once with a disposable account. Both retained their Keychain sessions across offline launches and renewed them online without the password. Signing out on the simulator left the Mac able to renew its session. Both devices cleared their own Keychain entries on sign-out. Physical iPhone testing remains open. To repeat just this test with a disposable account, use `--sessions` as described in [the rehearsal guide](Documentation/ShootRehearsal.md#repeat-the-automated-rehearsal).

### Phase 7 verification · 30 December 2026

A separate Mac test build prepared a synthetic film. An iPhone 17 simulator downloaded it, logged four takes offline, kept the pending edits across relaunch and an in-place reinstall and uploaded revision 2. The Mac recovered the same shot groups, favourites, notes, shared links and three attachments. A clean offline restore and a separate clean cloud Sync both reproduced the same film. The arm64 iPhone build compiled without signing. See [the full test and remaining device steps](Documentation/ShootRehearsal.md).

### Phase 6 verification · 30 December 2026

Both Xcode targets built. The Mac Upload form and iPhone 17 simulator Sync form opened. After migration, both stored film payloads, pending flags, generations and file hashes matched their respective pre-upgrade backups. At this stage, personal signup and physical iPhone testing were pending. Personal signup later succeeded as recorded [above](#last-known-personal-film).

Two isolated Swift clients used the hosted project with a disposable account and a synthetic film. They signed in separately, transferred an attachment, sent an edit back, rejected a stale upload and restored the prior film after reopening the store. The test account, snapshot and object were removed. This isolated test uploaded no personal film. `Tests/HostedChecks.swift` requires an empty disposable account with an @example.invalid address in `SLATE_TEST_EMAIL` and its password on standard input. Run it only with dedicated test credentials and retire the fixture afterward.

For repeatable checks, run the following from the project root. The SQL checks require PostgreSQL tools on PATH and create a temporary local cluster with TCP disabled.

```sh
mkdir -p .build
xcrun swiftc Shared/{Workspace,Film,LocalStore,FadeIn,Revision,CloudTransfer,SessionKeychain,SupabaseClient}.swift Tests/TransferChecks.swift -o .build/transfer-checks && .build/transfer-checks
python3 Tests/check_sync_sql.py
```

Temporary stores cover divergent changes, attachment reuse, invalid bytes, interrupted uploads, a lost acknowledgment after relaunch, changes during transfer, wrong accounts and recovery. PostgreSQL checks cover two owners, missing files, simultaneous writers and idempotent retry. The hosted database also rejected an anonymous read and passed isolation checks using synthetic identities.

### Phase 5 verification · 30 December 2026

The personal Mac app, Mac rehearsal app and iPhone simulator target built with Xcode. Navigation, storage, backup, import and migration checks passed. The iPhone build was compiled after moving the editors into Shared. This phase’s interactive work was on macOS.

- In a separate rehearsal store at 1100 points, Scene 04 accepted a shot and two takes. The second was starred with a test filename and note. Flagging the shot for reshoot kept both takes visible and named the outstanding shot at wrap. After marking it complete and wrapping, only the favourite appeared in Post-production. Removing the duffel link from 04 preserved its use in 07. Reopening retained the takes and suggested 04B.
- A temporary copy used an 810-point initial window width and a distinct window ID. On relaunch the saved shots, star, filename and note were present. Both the shot menu and keyboard commands switched shots. The third take went under 04B. A note entered through Post-production appeared in Pre-production. The Add Document command opened the PDF picker and cancelling preserved the film. The scene wrapped with three takes and no outstanding shots.
- The personal store and both attachment digests passed integrity checks. The rehearsal data remained isolated. Native photo imports, bulk resource editing, VoiceOver and device-to-device transfers were outside this rehearsal.

### Phase 4 verification · 30 December 2026

Both Xcode schemes built. The shared navigation, storage and import checks passed. The temporary storage test exercised scene insertion, duplicate rejection, resource linking, attachment backup, a reshoot, wrap and reopen. It verified that take details and favourites survived reopening the store.

On the iPhone 17 simulator running iOS 27.3, a separate rehearsal installation created shot 04A, logged two takes, starred the second, entered a test filename, marked the shot complete and wrapped Scene 04. Production showed two takes and no outstanding shots. Post-production showed just Take 2 under 04A with the correct filename. Removing the duffel link from Scene 04 preserved Scene 07’s link. Dark mode with extra-extra-extra-large text was checked on the favourite list. The normal installation retained both prop links and no rehearsal shots. The disposable app was removed and the original appearance and text size restored.

Physical iPhone installation was deferred by choice. Full native PDF, photo, backup and draft picker round trips, extended keyboard handling, repeated app switching and VoiceOver remain manual checks.

### Phase 3 verification · 30 December 2026

Both Xcode 27.3 schemes built. The Mac and iPhone 17 simulator stores retained the Phase 2 scene IDs and notes. Checks compared all 256 script paragraphs and styles, 11 scene links and both file digests with the local originals. The imported film has nine breakdowns, 14 inventory entries, 18 locations and seven casting rows. On Mac, Scene 04 and Scene 11 opened different parts of the reader. Scene 04’s breakdown expanded and the PDF opened from Documents.

The navigation and storage suites passed again. The import suite uses temporary films to exercise invalid input, ambiguous headings, a same-filename revision, insertion, movement, dialogue changes, renumbering, archiving, reinstatement, stale reviews and whole-film rollback after relaunch. It checks the private DATURA migration and backup round trip when the index is available. Applying a revision through the native file picker and testing on a physical iPhone remain pending.

### Phase 2 verification · 29 December 2026

Both targets built with Xcode 27.3. The Mac app and iPhone 17 simulator displayed the saved scene list, Backups control and both Edit Notes fields. The storage tests use disposable Mac stores and synthetic files. They exercise the same bindings as the apps. The native file pickers and a physical iPhone still need end-to-end testing.

- A second process read both notes saved by the first. A stale save retained the draft for export and preserved the newer disk copy.
- An exported film restored into a separate store with matching IDs, shot and take order, starred takes, linked resources, archived scenes and identical attachment bytes. Switching to the previous copy worked after reopening.
- The checks rejected bad links, duplicate IDs, broken numbering, unsupported versions, damaged data and missing files. A blocked file write left the old film active. A deliberately emptied film stayed empty.
- The SwiftData migration test opened a minimal baseline store, retained the film and files, saved another edit and reopened the result.

### Phase 1 verification · 29 December 2026

Both schemes built with Xcode 27.3 (27C47) on an Apple silicon Mac running macOS 27.3. The shared navigation checks passed for 11 distinct scenes, four scene sections and five resource categories.

- **Mac** — Slate launched locally. Scene 04 opened Production. Switching to Resources and back preserved the selected scene.
- **iPhone 17 simulator** — Slate launched on iOS 27.3 (24C64). The DATURA list showed all 11 scenes. Expanding Scene 04 showed Script, Pre-production, Production and Post-production. Production opened under Apartment Search. Back kept the scene expanded. Resources listed Screenplay, Documents, Prop Inventory, Locations and Casting & Crew. Returning to Scenes worked.

Physical iPhone signing, installation and testing remain pending.

See [the roadmap](Documentation/DevelopmentRoadmap.md) and [project guide](AGENTS.md).
