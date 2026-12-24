# Deskdrift

Deskdrift is a lightweight macOS menu bar app for keeping your Mac awake and performing optional desktop actions during a session. It runs locally, and your settings stay on your Mac.

## Download

[Download Deskdrift 1.10.2 for macOS](https://github.com/nxsa/deskdrift/releases/download/v1.10.2/Deskdrift-1.10.2.dmg)

Open the DMG and drag Deskdrift into Applications. The app requires macOS 14 or later. This build is signed with an Apple Development certificate and is not notarized, so macOS may show an additional first-open warning.

## Start a session

Open Deskdrift from Applications or its menu bar icon, choose a duration, enable any actions you want, and select **Start session**. Closing the window leaves Deskdrift available in the menu bar.

Press **Control–Option–Command–Period** from any app to stop a running session.

With all desktop actions switched off, Deskdrift keeps your Mac and display awake without Accessibility access. To use desktop actions, open **Settings** in Deskdrift and enable it under **System Settings → Privacy & Security → Accessibility**. macOS may ask you to quit and reopen the app after granting access.

## Desktop actions

| Action | What it does |
| --- | --- |
| Move pointer | Glides to a random nearby point on the current display. Reduce Motion makes the glide shorter and straight. Moving your mouse interrupts the glide. |
| Scroll | Alternates three lines down and three lines up. |
| Tap Shift | Presses and releases Shift. |
| Click pointer | Clicks at the current pointer position, outside Deskdrift's own windows. |
| Switch tabs | Advances one tab in a supported foreground browser, including Safari, Chrome, Firefox, and Edge. |
| Switch apps | Cycles through visible, open applications on your Mac. |

Actions take turns at the selected interval after five seconds of idle time. A session ends at its time limit, when you stop it, or when your Mac locks or sleeps.

## Build

Open **Deskdrift.xcodeproj** in Xcode, choose the **Deskdrift** scheme and **My Mac**, then press **⌘R** to run or **⌘U** to run the tests.

Deskdrift uses automatic Apple Development signing. Select your team in **Signing & Capabilities**. Keep the same team, signing identity, and bundle identifier (`com.cadmus.deskdrift`) across builds so macOS can recognize the app for Accessibility access. Moving from an ad hoc signed build to this signing identity requires granting Accessibility access again.

To build a release app:

```sh
xcodebuild build -project Deskdrift.xcodeproj -scheme Deskdrift \
  -configuration Release -destination 'platform=macOS' \
  -derivedDataPath .build/DerivedData ONLY_ACTIVE_ARCH=YES
ditto ".build/DerivedData/Build/Products/Release/Deskdrift.app" "dist/Deskdrift.app"
```

The interface is in `App/`, session timing and desktop input are in `Core/`, and tests are in `Tests/`.
