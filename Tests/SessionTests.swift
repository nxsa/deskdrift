import Foundation
import CoreGraphics
import Testing

@MainActor
private final class TestDesktop: DesktopDriving {
    var hasAccess = true
    var isUnlocked = true
    var isIdle = true
    var awake = false
    var actions: [DesktopAction] = []
    func beginSession() { awake = true }
    func endSession() { awake = false }
    func perform(_ action: DesktopAction) -> Bool {
        actions.append(action)
        return true
    }
}

@MainActor
struct SessionTests {
    private let desktop = TestDesktop()
    private let defaults = UserDefaults(suiteName: "DeskdriftTests." + UUID().uuidString)!
    private var session: Session { Session(desktop: desktop, defaults: defaults) }

    @Test func permissionIsRequiredOnlyForInput() {
        let model = session
        desktop.hasAccess = false
        model.start(at: 0)
        #expect(!model.isRunning)
        #expect(!desktop.awake)
        model.preferences.actions = []
        model.start(at: 0)
        #expect(desktop.awake)
        #expect(model.isRunning)
        model.tick(uptime: 100)
        #expect(desktop.actions.isEmpty)
        model.stop()
        #expect(!desktop.awake)
    }

    @Test func actionsRespectPacePhysicalInputAndStop() {
        let model = session
        model.preferences.actions = [.shift, .move]
        model.preferences.pace = .frequent
        model.start(at: 100)
        model.tick(uptime: 105)
        #expect(desktop.actions.isEmpty)
        desktop.isIdle = false
        model.tick(uptime: 115)
        #expect(desktop.actions.isEmpty)
        desktop.isIdle = true
        model.tick(uptime: 116)
        model.tick(uptime: 117)
        model.tick(uptime: 150)
        #expect(desktop.actions == [.move, .shift])
        model.stop()
        model.tick(uptime: 170)
        #expect(desktop.actions.count == 2)
        #expect(!desktop.awake)
    }

    @Test func deadlineWinsOverAnActionDueAtTheSameTime() {
        let model = session
        model.preferences.length = .five
        model.start(at: 1_000)
        model.tick(uptime: 1_300)
        #expect(!model.isRunning)
        #expect(!desktop.awake)
        #expect(desktop.actions.isEmpty)
    }

    @Test(arguments: [true, false]) func lossOfDesktopOrPermissionStopsInput(lock: Bool) {
        let model = session
        model.start(at: 0)
        if lock { desktop.isUnlocked = false } else { desktop.hasAccess = false }
        model.tick(uptime: 60)
        #expect(!model.isRunning)
        #expect(!desktop.awake)
        #expect(desktop.actions.isEmpty)
    }

    @Test func earlierPreferencesKeepManualSettingsAndOpenStopped() throws {
        let now = Calendar.current.dateComponents([.weekday, .hour, .minute], from: .now)
        let legacy: [String: Any] = [
            "actions": ["move", "scroll"], "pace": 10, "length": 30,
            "schedule": ["enabled": true, "hour": try #require(now.hour),
                         "minute": try #require(now.minute), "weekdays": [try #require(now.weekday)]],
        ]
        defaults.set(try JSONSerialization.data(withJSONObject: legacy), forKey: "preferences.v1")
        let model = session
        model.connect()
        defer { model.disconnect() }
        model.tick()
        #expect(model.preferences.actions == [.move, .scroll])
        #expect(model.preferences.pace == .frequent)
        #expect(model.preferences.length == .thirty)
        #expect(!model.isRunning)
        #expect(!desktop.awake)
    }

    @Test func quartzShiftIsReleasedAndScrollDirectionAlternates() {
        var events: [CGEvent] = []
        let mac = MacDesktop { event, _ in events.append(event) }
        #expect(mac.perform(.shift))
        #expect(mac.perform(.scroll))
        #expect(mac.perform(.scroll))
        #expect(events.map(\.type) == [.flagsChanged, .flagsChanged, .scrollWheel, .scrollWheel])
        #expect(events.map { $0.flags.contains(.maskShift) }.prefix(2) == [true, false])
        #expect(events.suffix(2).map { $0.getIntegerValueField(.scrollWheelEventDeltaAxis1) } == [-3, 3])
    }

}
