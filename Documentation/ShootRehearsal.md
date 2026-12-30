# Slate · Shoot rehearsal

## What passed on 30 December 2026

A Mac test build and the iPhone 17 simulator running iOS 27.3 used the same temporary account on the hosted Slate project. Separate test app IDs and stores kept the personal installations out of the run. The test builds bundled only the public project settings from the private seed directory. A generated screenplay, floor plan PDF and small PNG stood in for the film files.

| Check | Observed result |
| --- | --- |
| Prepare on Mac | Revision 1 contained scenes 04 and 07, one shared prop, a confirmed location, a casting record, a pre-production note and three files. |
| Sync to a clean iPhone simulator | The film matched the Mac payload. Both scene anchors, the resource links, the parsed screenplay, the PDF page and the decoded image passed checks. |
| Shoot offline | The test app's network client returned an offline error. Scene 04 recorded two takes each for 04A and 04B. Only 04B remained when it was marked for reshoot. Its pickup completed the shot. The scene was then wrapped. |
| Relaunch and install over the app while offline | The film still matched the post-shoot payload. The local edits remained pending against revision 1. A portable backup was saved outside the simulator. |
| Upload on iPhone and Sync on Mac | Revision 2 identified iPhone as the source. The Mac saw the same four takes, both edit notes and two favourites. The result survived another offline Mac launch. |
| Recover on separate clean installations | An offline backup restore recovered the post-shoot film as pending work. An independent cloud download recovered the same film at revision 2 with no pending edits. Both reopened the three attachments. |

Post-production grouped **A002.mov** with “Best entrance” under 04A and **B002.mov** with “Clean pickup” under 04B. The rejected take retained its missed-focus note. These are fictional filenames. No footage was transferred.

The runner compared the full SHA-256 digest of the encoded film across devices and checked attachment content separately. It used the shared editing, persistence, transfer and favourite-grouping code through an automated test entry point. The offline condition applied to the rehearsal app’s Supabase requests. The operator did not manually tap through this run or change the computer’s network settings.

The disposable account, film, files and temporary cleanup policy were removed. The personal film was never uploaded by this test.

## Repeat the automated rehearsal

Use Xcode with a booted iPhone simulator, the ignored Seed/Private/Cloud.json configuration and an empty disposable test account with a verified address ending in @example.invalid. Use a dedicated test project when available. The runner rejects other addresses and existing remote films. It replaces the app entry point only in a temporary project copy.

Run `xcrun simctl list devices booted` and choose the simulator’s UDID. From the repository root in zsh, use the following commands. The test password is read silently and passed on standard input.

```zsh
read "SLATE_TEST_EMAIL?Disposable test email: "
read "SIMULATOR_UDID?Simulator UDID: "
read -rs "TEST_PASSWORD?Disposable test password: "
printf '\n'
printf '%s\n' "$TEST_PASSWORD" | SLATE_TEST_EMAIL="$SLATE_TEST_EMAIL" python3 Tests/run_shoot_rehearsal.py "$SIMULATOR_UDID"
unset TEST_PASSWORD
```

For the sign-in checks alone, add `--sessions` to the Python command. The runner signs in once per test device and relaunches without credentials. It changes the local expiry time to test renewal, blocks the network for the offline check, then tests independent sign-out. This mode uses an empty account and never uploads a film.

Only the uniquely identified test app is reinstalled and removed. After running, remove the disposable owner's objects from the private bucket using the Storage dashboard, then retire that test user. Confirm the test owner's film was removed. Do not use the personal account for the runner.

## Remaining physical iPhone 13 check

The unsigned arm64 device build compiled with a minimum target of iOS 17. Xcode listed simulators only. Installing over a simulator app does not exercise Apple signing, device trust or expiry of a real provisioning profile.

1. Confirm the phone's iOS version. Export any existing local work to a private location outside Slate and check that the export is accessible.
2. Follow Apple's [device setup](https://developer.apple.com/documentation/xcode/running-your-app-in-simulator-or-on-a-device) and [Developer Mode guide](https://developer.apple.com/documentation/xcode/enabling-developer-mode-on-a-device). Pair the unlocked phone with the Mac. Sign in to Xcode with the Apple Account for development.
3. In Slate.xcodeproj select the Slate-iPhone target, automatic signing and the Personal Team. Use a consistent bundle identifier. Select the physical phone as the run destination and press Run.
4. Rehearse with non-sensitive test material. Record the app version, signing team, bundle identifier and device OS. Check an offline take, a favourite, a note and an attachment after closing and reopening. Export before reinstalling. Rebuild over the existing app with the same identity and recheck the pending work before uploading.
5. Repeat after profile expiry. Apple lists a seven-day provisioning period under [Personal Team limits](https://developer.apple.com/support/compare-memberships/). Keep an independent backup and upload finished work before a shoot or reinstall. Avoid deleting the app to renew signing.
6. With connectivity back, upload on the phone and review the revision on the Mac before choosing Sync. Confirm the filenames, favourites, shot counts and links. Only uploaded revisions are recoverable from the server.
