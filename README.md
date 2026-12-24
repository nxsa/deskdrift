# Deskdrift

Deskdrift is a local macOS utility for manually started keep-awake sessions and desktop actions. All features run offline. Your settings stay in your Mac user account.

## Use the app

Open **Deskdrift** in Finder. Choose a duration, turn on the actions you want, and click **Start session**. Closing the window keeps the app available through the Deskdrift icon in the menu bar. **Control–Option–Command–Period** stops a running session from another app.

For desktop actions, click **Open Settings** and enable **Deskdrift** under **Privacy & Security → Accessibility**. If macOS asks you to reopen the app, do so. With all six actions switched off, the timer keeps your Mac and display awake without requiring Accessibility access.

| Action | Behavior |
| --- | --- |
| Move pointer | Glides to a random nearby point on the current display along a gentle curve. With Reduce Motion enabled, the glide is shorter and follows a straight path. Moving your mouse interrupts the glide. |
| Scroll | Alternates three lines down and three lines up. |
| Tap Shift | Presses and releases Shift. |
| Click pointer | Single-clicks at the current pointer position, outside Deskdrift’s own windows. |
| Switch tabs | Advances one tab in a supported foreground browser, including Safari, Chrome, Firefox, and Edge. |
| Switch apps | Cycles through visible, open applications on your Mac. |

Selected actions take turns at the chosen interval and wait for five seconds of idle time. A session ends at its time limit, when you stop it, or when the desktop locks or sleeps.

## Build and test

Open **Deskdrift.xcodeproj** in Xcode 16 or later. Choose the **Deskdrift** scheme and **My Mac**, then press **⌘R** to run or **⌘U** to test. The project uses automatic Apple Development signing. For your own builds, select your team in Signing & Capabilities. Keep the same team, signing identity and bundle identifier across updates so macOS can recognize Deskdrift for Accessibility. Switching from an ad hoc build may require granting access again.

To build the release app from this folder, run

```sh
xcodebuild build -project Deskdrift.xcodeproj -scheme Deskdrift \
  -configuration Release -destination 'platform=macOS' \
  -derivedDataPath .build/DerivedData ONLY_ACTIVE_ARCH=YES
ditto ".build/DerivedData/Build/Products/Release/Deskdrift.app" "dist/Deskdrift.app"
```

The deployment target is macOS 14 or later. The app’s interface is in `App/`. Session timing, shortcuts, and desktop input are in `Core/`. The tests in `Tests/` exercise the session lifecycle and capture generated Quartz events.
