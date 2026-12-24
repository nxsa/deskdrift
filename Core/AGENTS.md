# Core

## Overview

This area owns session timing, preferences, keyboard shortcuts, and desktop input. The app UI depends on these types to manage sessions and perform optional actions on the Mac.

## Key files

| File | Owns |
|---|---|
| `Session.swift` | Session state, timer, preferences, and action scheduling |
| `Preferences.swift` | Codable session settings, available actions, durations, and intervals |
| `MacDesktop.swift` | Accessibility checks, idle detection, and Core Graphics input events |
| `StopShortcut.swift` | Global stop shortcut registration |
| `PointerGlide.swift` | Pointer movement path calculation |

## Conventions

- Keep platform input behind the `DesktopDriving` protocol so session tests can provide a fake driver.
- Gate desktop actions on Accessibility permission and keep the no action keep awake path available without that permission.
- Keep mutable session behavior on the main actor.
- Add or update Swift Testing coverage in `Tests/` for changes to session rules or pointer movement.

## Gotchas

- macOS can require the app to be quit and reopened after Accessibility permission changes.
- Session activity stops when the Mac locks or sleeps, as wired by the app delegate.

_Drafted by /audit from the repo, worth a quick human pass. Edit freely: once a line stops matching this draft, later runs treat it as curated and will flag rather than overwrite it._
