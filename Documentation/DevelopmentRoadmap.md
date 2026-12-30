# Slate · Development roadmap

## Resume here · 30 December 2026

**Next is Phase 8, visual refinements and small additions.** Saket paused here for about a month. No changes for Phase 8 have been specified yet. Start by asking which screen or feature to tackle first. Work one change at a time, keep updates short and preserve the minimal native design on both platforms.

- The last app commit at this handoff was `d70d2a4`. Both targets build. The shared account form has visible fields. Keychain persistence, renewal and independent sign-out passed on Mac and the iPhone 17 simulator.
- Saket verified his Slate account, uploaded DATURA from Mac and synced revision 1 to the simulator. A pre-production test note from the simulator then appeared in Scene 01 on Mac. Treat both stores as live work. Check their current revisions and pending edits before replacing either. Keep test data separate.
- Physical iPhone 13 installation, signing and renewal are still open. See [the device checklist](ShootRehearsal.md). The simulator is sufficient for the design work.
- The first email verification succeeded despite a localhost redirect. Review the confirmation redirect and registration settings if revisiting Auth. Closing registration has not been verified.

### If Supabase is paused on return

Keep both local stores intact. Try **Resume project** in the [Slate dashboard](https://supabase.com/dashboard/project/tzwogzpncigxkopouvzd) first. See [Supabase's pause and recovery policy](https://supabase.com/docs/guides/platform/free-project-pausing). Local editing works offline. Upload sends the film and Sync replaces a local copy after confirmation.

For a replacement backend, preserve a private portable export from each device with unique edits. Set up [the schema, private bucket and configuration](Synchronisation.md), then use a fresh isolated store and reauthenticate. Verify a restored export and its attachments before uploading to the new project. Slate binds its local transfer history to the original project and user, so changing the project URL alone will not migrate it. Keep the original installations until a clean download has been verified.

**Phase 1 complete.** Both native apps built and launched. Scene 04 → Production and Resources were verified on macOS 27.3 and an iPhone 17 simulator running iOS 27.3. Shared navigation checks passed. See the [build commands and verification record](../README.md).

**Phase 2 complete.** SwiftData stores the local film. Both apps expose the same two editable note fields per scene. Cross-process autosave, migration, file integrity, backup restore and rollback passed in temporary Mac stores. See [Phase 2 verification](../README.md#phase-2-verification--29-december-2026).

**Phase 3 complete.** The personal builds load the screenplay, breakdowns, PDF and shared resources. Migration retained existing scene IDs and notes on Mac and the iPhone 17 simulator. Automated draft revision and recovery tests passed in temporary stores. See [Phase 3 verification](../README.md#phase-3-verification--30-december-2026).

**Phase 4 implemented and rehearsed on the iPhone 17 simulator.** Scenes, breakdowns, resources, shots, takes, favourites and wrap controls are available on iPhone. The filmmaker chose simulator testing for this iteration. See [verification and outstanding checks](../README.md#phase-4-verification--30-december-2026). Physical device validation remains separate.

**Phase 5 implemented and rehearsed on Mac.** The desktop workspace supports editing, scene production and favourite review in wide and compact layouts. The keyboard and pointer rehearsal used a separate local film. See [Phase 5 verification](../README.md#phase-5-verification--30-december-2026) and [Mac shortcuts](../README.md#work-through-a-scene-on-mac).

**Phase 6 implemented and tested with synthetic data.** Both apps have manual Upload and Sync, conflict checks, local export and recovery. The free hosted project passed a two-way Swift client test. See [Phase 6 verification](../README.md#phase-6-verification--30-december-2026).

**Phase 7 passed on the Mac and iPhone 17 simulator.** A synthetic shoot survived offline restart, an in-place simulator reinstall, transfer in both directions and separate clean restores from backup and Supabase. [Physical signing and reprovisioning](ShootRehearsal.md) remain unverified on the iPhone 13.

## Build sequence after design review

| Phase | Work | Evidence needed to finish |
| --- | --- | --- |
| 1 · Foundation | Confirm device OS versions and Xcode, isolate version control under Slate, choose app identity and signing, create native targets and shared Swift code. | Both targets launch. Record reproducible build and test commands. |
| 2 · Local persistence | Implement [models](DataModels.md), local files, stable IDs, automatic local saving and migration tests. | An offline edit survives relaunch. Export and reimport a test snapshot with all links intact. |
| 3 · DATURA | Implement [Fade In import](Architecture.md), one-time initial data, reader, revision review and rollback. | Read 11 scenes. Confirm 03–11 breakdowns. Insert a scene, change dialogue, renumber and omit a scene without losing production data. |
| 4 · iPhone | Implement the [approved direction](DesignSystem.md), Scenes and Resources. | Rehearse the [Scene 04 workflow](ProductRequirements.md) offline on the iPhone 17 simulator. Defer physical installation for now. Check dark mode, large text, keyboard and repeated app switching. |
| 5 · Mac | Build the reviewed desktop layout and keyboard interactions using the shared core. | Complete the same workflow with keyboard and pointer in narrow and wide windows. |
| 6 · Supabase | Choose sign-in, configure private storage and database access, implement [Upload and Sync](Synchronisation.md) with recovery. | Transfer in both directions, reject stale uploads and recover a test backup. |
| 7 · Shoot rehearsal | Prepare on Mac, Sync to iPhone, shoot offline, Upload and review on Mac. | Verify counts, stars, notes, resource links and attachments after app restart, device reprovisioning and a clean test restore. |

## Decisions still needed

- Before physical iPhone testing, confirm the phone’s iOS version and record the signing and installation steps using the free Apple account.
- Decide when to prune unused files. Keep older exports outside the app before replacing the film or reprovisioning.

Mark a phase complete only with evidence. Keep prototype interactions and real device results distinct. Return to the [project guide](../AGENTS.md) for the full documentation map.
