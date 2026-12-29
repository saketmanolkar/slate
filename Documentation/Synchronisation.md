# Slate · Synchronisation

**Upload sends this device's film to Supabase. Sync brings the remote film to this device.** Both are manual. Local saves continue offline. Reconnecting leaves pending edits on the device until Upload succeeds.

## A shoot day

| Device | Action | Result |
| --- | --- | --- |
| Mac | Prepare Scene 04 and Upload | The server accepts revision 11. |
| iPhone | Sync before leaving | The phone has revision 11 including its files. |
| iPhone | Work offline and record take notes | The phone still has base revision 11 plus local edits. |
| iPhone | Upload after the shoot | The server accepts revision 12 if 11 is still current. |
| Mac | Sync and open Post-production | The Mac sees the new favourites grouped by shot. |

Only uploaded work can be recovered from the server. The latest snapshot alone cannot recover an earlier version after accidental replacement.

## Proposed transfer contract

One owner-scoped film record holds a monotonically increasing revision, schema version, snapshot ID, timestamp, originating device label and complete structured JSON payload. A manifest references private immutable files for the screenplay, PDFs and location photos. Reuse unchanged objects. Exclude footage, credentials, absolute paths and device-only state. The revision protects transfers and is independent of screenplay drafts.

### Upload

1. Capture a consistent local copy and its edit generation. Validate IDs, relationships and required files.
2. Authenticate the owner. Stage any new files under unique object names. An interrupted upload leaves the current snapshot readable.
3. Ask the server to publish only if the stored revision equals the device's base revision. Compare and write in one database transaction. Handle first creation with an owner-scoped uniqueness constraint. A new installation must never replace an existing remote film by default.
4. On success remember the accepted revision. Clear pending status only if no further local edits occurred. If the response is lost, check the snapshot ID before retrying.
5. If the revision is stale, keep both copies and block the overwrite. Show the conflict path below.

### Sync

1. Check the remote revision and local pending state. If unchanged, report that no download is needed and retain local edits.
2. For divergent copies, stop and offer to preserve local work before any replacement. Download the candidate and its referenced files to separate storage.
3. Check schema support, file completeness, integrity, links and available space. Recheck whether local edits arrived during download. Cancel or retry on failure.
4. Save a recoverable local backup, then switch to the validated dataset and files together. Keep the prior version usable after an interruption. Advance the base revision only after successful replacement.

### When both devices changed

A revision mismatch detects a conflict. It cannot merge changes. Proposed version-one recovery is to preserve a separate export of local changes as a complete copy, show the remote and local timestamps, then let the filmmaker explicitly choose to sync and reapply the few differing edits manually. Keep Cancel available. Confirm the recovery UI before implementation.

## Access and recovery

Use one authenticated owner on both devices. Enforce ownership for database reads, writes and file access. Keep files private and never embed privileged service credentials. Test access denial with a second test account. An expired session or paused backend should leave local editing available. Keep screenplay rollback separate from pre-sync backup so one operation cannot erase the other recovery path.

Target the free plan. Recheck [Supabase limits](https://supabase.com/pricing) and [project pausing](https://supabase.com/docs/guides/platform/free-project-pausing) at setup. Review [database policies](https://supabase.com/docs/guides/database/postgres/row-level-security) and [file policies](https://supabase.com/docs/guides/storage/security/access-control). Sign-in method, remote backup retention, export format and cleanup of unreferenced files are open.

## Failure tests

Simulate simultaneous uploads from one base revision, lost acknowledgements, a missing photo, invalid JSON, insufficient disk space, local edits during transfer, a paused project and an app restart during replacement. In each case verify that the last good film and pending work remain accessible. Restore on a clean test device before trusting this workflow with a shoot.
