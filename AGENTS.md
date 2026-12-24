# Deskdrift

## Stack

- **Language / Runtime**: Swift 6, macOS 14 or later
- **Framework**: SwiftUI and AppKit
- **Key dependencies**: Apple frameworks, including Observation, CoreGraphics, ApplicationServices, and Carbon
- **Package manager**: Xcode project, no external package manager is configured

## Build approach

<TBD, set by /scope>

## Commands

Open `Deskdrift.xcodeproj` in Xcode and choose the `Deskdrift` scheme and `My Mac` destination.

```sh
# Build
xcodebuild build -project Deskdrift.xcodeproj -scheme Deskdrift -configuration Debug -destination 'platform=macOS'

# Test
xcodebuild test -project Deskdrift.xcodeproj -scheme Deskdrift -destination 'platform=macOS'
```

## Rules

- Keep the bundle identifier `com.cadmus.deskdrift` stable so macOS can retain Accessibility permission across builds.
- Keep user settings local in `UserDefaults`.
- Keep app views and scene setup in `App/`, session behavior and desktop interaction in `Core/`, and tests in `Tests/`.
- Put desktop input behind `DesktopDriving` so session behavior can be tested without sending real input.
- Desktop actions require Accessibility access. Keeping the Mac awake without desktop actions does not.
- Use Swift Testing for the existing test suite.

## Agent skills

- [SwiftUI](.agents/skills/swiftui/): `FradSer/skills`, SwiftUI architecture, state, concurrency, accessibility, performance, and testing

## MCP servers

- Xcode MCP (recommended)

## Context files

- [Core/AGENTS.md](Core/AGENTS.md): desktop input, Accessibility permission, and session behavior

_Drafted by /audit from the repo, worth a quick human pass. Edit freely: once a line stops matching this draft, later runs treat it as curated and will flag rather than overwrite it._
