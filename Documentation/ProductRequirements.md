# Slate · Product requirements

**Version one** serves one person making DATURA. The filmmaker writes in Fade In, prepares scenes on a Mac, decides shots during the shoot, logs takes on an iPhone and returns to the Mac to edit. Both devices must support the whole workflow offline.

## Scenes

Launch directly into the film in screenplay order. Show only number, name and setting on each collapsed row. Opening a scene reveals four destinations. The filmmaker can also add, edit and remove scenes manually. Confirm destructive actions and preserve work when the script changes.

| Destination | Behaviour |
| --- | --- |
| Script | Open the full read-only screenplay at the selected heading. Allow scrolling to earlier and later scenes. |
| Pre-production | Edit the scene breakdown and open Edit Notes. |
| Production | Create shots on set, log takes, mark favourites, review outstanding shots, wrap or reopen the scene. |
| Post-production | Show only Edit Notes and Favourite Takes grouped by shot. Include take number, original video filename and notes when present. |

### Pre-production

Seed the existing breakdowns for Scenes 03–11 from the filmmaker's pre-production document. Start 01 and 02 with empty breakdown entries. Preserve Setting from the screenplay. Include Complexity, Cast, Extras, Locations, Props, Vehicles, Costumes, Makeup, Set dressing, Sound, Special equipment, Stunts / safety, Continuity, Post-production requirements and Permissions where available.

Each category supports adding, editing and removing individual entries. Allow additional categories and removal of categories. Keep shared inventory intact when removing a link. Preserve free-form instructions such as continuity notes without splitting every comma into a separate item.

### On set

1. Open Production and create a shot. Suggest an editable number such as 04A. Description is optional.
2. After each recording, add a take. Generate the number. Allow immediate saving with no additional input. The only other fields are favourite, notes and video filename.
3. Star or unstar directly from the take list. Multiple takes can be favourites. Allow editing and deletion of shots and takes.
4. Mark shots complete or flag a reshoot independently of favourites. Show remaining known shots. The filmmaker decides when to wrap, even if their plans change. Reopening retains earlier logs.

### Editing

One Edit Notes page per scene has two stacked, independently editable free-form fields, Pre-production above Post-production. Both entry points show both fields. Save locally while writing. A take note belongs to its take. Favourite Takes reflects current stars, filenames and notes without duplicate entry.

## Resources

| Section | Contents |
| --- | --- |
| Screenplay | One current Fade In file. Read it or choose Update Screenplay. |
| Documents | A flat, expandable list of PDFs, starting with DATURA PRE PROD.pdf. Add, view offline, rename and delete individual copies. |
| Prop Inventory | Name, quantity, Pending / Arranged / Acquired, notes and linked scenes. |
| Locations | Script location name, actual location, map link, Pending / Shortlisted / Confirmed, notes, reference photos and linked scenes. |
| Casting & Crew | Character, requirement and person. Add, edit and delete rows. Preserve unassigned roles. |

Adding a prop or location in a breakdown creates or links a shared resource. Search before creating a duplicate. Renaming it updates all uses. Unlinking affects only the selected scene. Confirm global deletion and show affected scenes. A scene can use multiple locations.

## Updating the screenplay

Import a new or revised .fadein file locally, even under the same filename. Preview additions, modifications, removals and uncertain matches. Apply only after review. Keep one recoverable prior version with its associated work. Preserve mapped production data, add new scenes with empty work and archive removed scenes. Keep the source read-only. See [Architecture](Architecture.md).

## Scope boundaries

Manual Upload and Sync replace the early automatic-sync idea. See [Synchronisation](Synchronisation.md). Version one excludes project switching, crew accounts, script writing, draft folders, AI breakdown generation, pre-shoot tests, progress bars, post-production checklists, in-app recording and footage storage.

## Acceptance example

In Scene 04, link the duffel bag also used in Scene 07. Log two takes offline, star the second and wrap. After reopening Slate the second take appears in Post-production with its filename and notes. Unlinking the bag from 04 preserves its entry in 07. After an upload from iPhone and a sync on Mac, the same choices are visible on both devices.
