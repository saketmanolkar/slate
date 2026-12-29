# Slate

Phase 1 builds the native navigation shell for DATURA. It uses a temporary 11-scene index. The scene sections and resource pages are placeholders. There is no persistent editing, screenplay import or network access in this build.

## Run with Xcode

Open Slate.xcodeproj and choose Slate-Mac with My Mac, or Slate-iPhone with an installed iPhone simulator. Press Run. For a physical iPhone, select the personal development team in Signing & Capabilities. The proposed identifier is com.saketmanolkar.slate. Verify its availability before installing. The initial deployment targets are macOS 14 and iOS 17.

Run these commands from the Slate directory once full Xcode and the iOS platform are installed.

```sh
xcodebuild -project Slate.xcodeproj -scheme Slate-Mac -destination 'platform=macOS' build
xcodebuild -project Slate.xcodeproj -scheme Slate-iPhone -destination 'generic/platform=iOS Simulator' build
mkdir -p .build
xcrun swiftc Shared/Workspace.swift Tests/WorkspaceChecks.swift -o .build/checks
.build/checks
```

## Verification record

On this Apple silicon Mac, Swift 6.0.3 from Command Line Tools compiled the shared and Mac sources directly. The installed tools have duplicate SwiftBridging module maps. The local build used a temporary compiler overlay under .build to mask the older duplicate, without changing system files. The resulting ad hoc signed .build/Slate.app launched and displayed Scene 04 and Production. The shared checks passed. The project property list, scheme target references and source memberships were validated separately.

Full Xcode and the iOS SDK were unavailable. The Xcode commands above remain unverified. The iPhone sources passed syntax parsing only. Before closing Phase 1, launch both schemes, expand Scene 04 on iPhone, open Production, return to Scenes and switch to Resources. Record the actual OS and runtime versions.

See [the roadmap](Documentation/DevelopmentRoadmap.md) and [project guide](AGENTS.md).
