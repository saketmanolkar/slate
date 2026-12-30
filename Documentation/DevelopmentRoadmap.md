# Slate · Development roadmap

**Phase 1 complete.** Both native apps built and launched. Scene 04 → Production and Resources were verified on macOS 27.3 and an iPhone 17 simulator running iOS 27.3. Shared navigation checks passed. See the [build commands and verification record](../README.md).

**Phase 2 complete.** SwiftData stores the local film. Both apps expose the same two editable note fields per scene. Cross-process autosave, migration, file integrity, backup restore and rollback passed in temporary Mac stores. See [Phase 2 verification](../README.md#phase-2-verification--29-december-2026).

**Phase 3 complete.** The personal builds load the screenplay, breakdowns, PDF and shared resources. Migration retained existing scene IDs and notes on Mac and the iPhone 17 simulator. Automated draft revision and recovery tests passed in temporary stores. See [Phase 3 verification](../README.md#phase-3-verification--30-december-2026).

**Next up is Phase 4, iPhone.** Complete the offline Scene 04 workflow, including editing breakdowns and resources, logging takes, selecting favourites, wrapping and reopening. Check the native file pickers on a test copy and verify installation on the filmmaker’s iPhone 13. Sync remains in Phase 6.

## Mac review

Use Scene 04 as the walkthrough. Keep the scene list available while reading the script. Compare takes with filenames and notes visible, change a favourite and verify the Post-production list. Find the duffel bag through Resources. Review where Upload, Sync and Update Screenplay live. Decide how wide the sidebar should be and how keyboard navigation should work.

## Build sequence after design review

| Phase | Work | Evidence needed to finish |
| --- | --- | --- |
| 1 · Foundation | Confirm device OS versions and Xcode, isolate version control under Slate, choose app identity and signing, create native targets and shared Swift code. | Both targets launch. Record reproducible build and test commands. |
| 2 · Local persistence | Implement [models](DataModels.md), local files, stable IDs, automatic local saving and migration tests. | An offline edit survives relaunch. Export and reimport a test snapshot with all links intact. |
| 3 · DATURA | Implement [Fade In import](Architecture.md), one-time initial data, reader, revision review and rollback. | Read 11 scenes. Confirm 03–11 breakdowns. Insert a scene, change dialogue, renumber and omit a scene without losing production data. |
| 4 · iPhone | Implement the [approved direction](DesignSystem.md), Scenes and Resources. | Run the [Scene 04 workflow](ProductRequirements.md) offline on the actual phone. Check dark mode, large text, keyboard and repeated app switching. |
| 5 · Mac | Build the reviewed desktop layout and keyboard interactions using the shared core. | Complete the same workflow with keyboard and pointer in narrow and wide windows. |
| 6 · Supabase | Choose sign-in, configure private storage and database access, implement [Upload and Sync](Synchronisation.md) with recovery. | Transfer in both directions, reject stale uploads and recover a test backup. |
| 7 · Shoot rehearsal | Prepare on Mac, Sync to iPhone, shoot offline, Upload and review on Mac. | Verify counts, stars, notes, resource links and attachments after app restart, device reprovisioning and a clean test restore. |

## Decisions still needed

- During Mac design, settle the window layout, shortcuts and behaviour for a manually added scene with no screenplay anchor.
- Before physical iPhone testing, confirm the phone’s iOS version and record the signing and installation steps using the free Apple account.
- Before sync work, confirm sign-in, storage limits, backup retention and how to recover divergent copies. Use test material before any live transfer.

Mark a phase complete only with evidence. Keep prototype interactions and real device results distinct. Return to the [project guide](../AGENTS.md) for the full documentation map.
