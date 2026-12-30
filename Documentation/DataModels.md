# Slate · Data models

[Film.swift](../Shared/Film.swift) and [Workspace.swift](../Shared/Workspace.swift) define the shared value types for [version one](ProductRequirements.md). SwiftData stores one versioned film payload. Array positions express order, and UUIDs identify records across edits and exports. The stored next take number survives deletion of the last take. The iPhone and Mac views use [FilmEditing.swift](../Shared/FilmEditing.swift) and FilmSession to edit these records. Sheet saves validate a candidate film before publishing it. Scene notes autosave while typing. Removing an attachment reference leaves the immutable bytes available for rollback.

## Identity and relationships

Give each record an app-owned stable ID that travels with the snapshot. Keep display numbers as strings so 04, 04A and 05 can coexist. Store screenplay order explicitly. A reordered scene keeps its ID and existing shot labels.

| Record | Fields and relationships |
| --- | --- |
| Film | Title, active screenplay reference, ordered scenes and film-wide resources. One film in version one. |
| Screenplay | Original filename, file reference, ordered styled paragraphs or equivalent reproducible index, scene anchors. One active source. |
| Scene | Number, name, setting, order, optional source anchor, archived state, wrapped state, pre-production note and post-production note. Owns categories and shots. |
| Category | Scene, label, order and category kind. Distinguish plain items, prop links and location links even if labels change. |
| Breakdown item | Category, order and text or a reference to a prop or location. |
| Shot | Scene, editable number, optional description, order and Open / Complete / Reshoot status. Owns takes. |
| Take | Shot, generated number, favourite flag, optional notes and optional video filename. Store the filename as text only. |
| Prop | Name, quantity, status and notes. Linked scenes come from the breakdown links. |
| Location | Name, actual location, map link, status, notes and reference photo IDs. Linked scenes come from the breakdown links. |
| Casting entry | Character, requirement and person. Allow an empty person. |
| Document | Display name and PDF file reference. Renaming keeps the same content. |
| File | Durable ID, kind, size, integrity information and immutable content reference. Resolve device-specific paths locally. |

## Rules to test

- A shot number is unique within its scene. A take number is unique within its shot. Suggest the next unused label and avoid renumbering recorded takes after deletion.
- Starring a take changes one flag. Query favourites by scene, group by shot and preserve shot and take order. An edited filename appears in Post-production immediately.
- Open and wrapped are user decisions. Flagging a reshoot is independent of favouriting takes. Reopening retains notes and take numbers.
- Edit Notes binds the same two scene fields in Pre-production and Post-production. Breakdown post-production requirements and per-take notes are distinct.
- A scene and shared resource have at most one link for the same resource kind. Unlinking one use leaves the resource and other links intact. Confirm deleting an entire linked resource or shot with takes.
- Omitted scenes remain archived with their links, files, statuses and child records. A permanent manual deletion requires a separate decision. Never drop an attachment while a retained backup still needs it.

## DATURA checks

The initial film has 11 scenes, nine populated breakdowns, 18 location entries to review and seven casting rows. The two streetlamp appearances link Scenes 02 and 08. Scene 07 spans multiple places. The 13 inventory groups yield 14 entries because the backpack and duffel bag are separate props. Each PDF category’s instructions stay together as one text item. Inventory and location links are stored separately. Preserve unknown quantities and unassigned people for review. Keep illustrative production data out of first launch.

## Device-only state

Keep local file paths, navigation state, authentication material, last acknowledged remote revision, pending upload status and recovery metadata outside the shared film payload. See [Synchronisation](Synchronisation.md).
