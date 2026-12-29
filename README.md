# Slate

Phase 1 builds the native navigation shell for DATURA. It uses a temporary 11-scene index. The scene sections and resource pages are placeholders. There is no persistent editing, screenplay import or network access in this build.

## Run with Xcode

Open Slate.xcodeproj and choose Slate-Mac with My Mac, or Slate-iPhone with an installed iPhone simulator. Press Run. For a physical iPhone, select the personal development team in Signing & Capabilities. The proposed identifier is com.saketmanolkar.slate. Verify its availability before installing. The initial deployment targets are macOS 14 and iOS 17.

Run these commands from the Slate directory once full Xcode and the iOS platform are installed.

```sh
xcodebuild -project Slate.xcodeproj -scheme Slate-Mac -destination 'platform=macOS,arch=arm64' -derivedDataPath .build/XcodeMac build
xcodebuild -project Slate.xcodeproj -scheme Slate-iPhone -destination 'generic/platform=iOS Simulator' -derivedDataPath .build/XcodePhone build
mkdir -p .build
xcrun swiftc Shared/Workspace.swift Tests/WorkspaceChecks.swift -o .build/xcode-checks
.build/xcode-checks
```

## Phase 1 verification · 29 December 2026

Both schemes built with Xcode 27.3 (27C47) on an Apple silicon Mac running macOS 27.3. The shared navigation checks passed for 11 distinct scenes, four scene sections and five resource categories.

- **Mac** — Slate launched locally. Scene 04 opened Production. Switching to Resources and back preserved the selected scene.
- **iPhone 17 simulator** — Slate launched on iOS 27.3 (24C64). The DATURA list showed all 11 scenes. Expanding Scene 04 showed Script, Pre-production, Production and Post-production. Production opened under Apartment Search. Back kept the scene expanded. Resources listed Screenplay, Documents, Prop Inventory, Locations and Casting & Crew. Returning to Scenes worked.

Physical iPhone signing, installation and testing remain pending.

See [the roadmap](Documentation/DevelopmentRoadmap.md) and [project guide](AGENTS.md).
