import Foundation
import Observation

@Observable @MainActor
final class Session {
    private let desktop: any DesktopDriving
    private let defaults: UserDefaults
    @ObservationIgnored private let shortcut = StopShortcut()
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var connected = false
    @ObservationIgnored private var nextActionAt: TimeInterval = 0
    @ObservationIgnored private var nextActionIndex = 0

    private struct Run {
        let start: TimeInterval
        let actions: [DesktopAction]
        let interval: TimeInterval
        let length: SessionLength
    }

    private var run: Run?
    private(set) var elapsed = 0
    private(set) var hasAccess: Bool
    private(set) var shortcutAvailable = true
    private(set) var message = ""

    var preferences: Preferences {
        didSet {
            guard preferences != oldValue else { return }
            if let data = try? JSONEncoder().encode(preferences) {
                defaults.set(data, forKey: "preferences.v1")
            }
            if !isRunning { message = "" }
        }
    }

    init(desktop: any DesktopDriving, defaults: UserDefaults = .standard) {
        self.desktop = desktop
        self.defaults = defaults
        hasAccess = desktop.hasAccess
        preferences = defaults.data(forKey: "preferences.v1")
            .flatMap { try? JSONDecoder().decode(Preferences.self, from: $0) } ?? Preferences()
    }

    var isRunning: Bool { run != nil }
    var displayLength: SessionLength { run?.length ?? preferences.length }
    var displaySeconds: Int { displayLength.seconds.map { max(0, $0 - elapsed) } ?? elapsed }
    var progress: Double {
        guard let seconds = displayLength.seconds else { return Double(elapsed % 60) / 60 }
        return min(1, Double(elapsed) / Double(seconds))
    }

    func connect() {
        connected = true
        refreshAccess()
        configureTimer()
    }

    func disconnect() {
        connected = false
        stop()
        configureTimer()
    }

    func refreshAccess() { hasAccess = desktop.hasAccess }

    func start(at uptime: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        guard !isRunning else { return }
        refreshAccess()
        guard desktop.isUnlocked else {
            message = "Unlock your Mac to start a session."
            return
        }
        guard preferences.actions.isEmpty || hasAccess else {
            message = "Allow Accessibility to start with desktop actions."
            return
        }
        let actions = DesktopAction.allCases.filter(preferences.actions.contains)
        let interval = TimeInterval(preferences.pace.rawValue)
        run = Run(start: uptime, actions: actions, interval: interval, length: preferences.length)
        elapsed = 0
        nextActionAt = uptime + interval
        nextActionIndex = 0
        message = actions.isEmpty ? "Keeping your Mac awake." : "Waiting for the first action."
        desktop.beginSession()
        if connected {
            shortcutAvailable = shortcut.register { [weak self] in self?.stop() }
        }
        configureTimer()
    }

    func stop(_ reason: String = "Session stopped.") {
        guard isRunning else { return }
        run = nil
        elapsed = 0
        desktop.endSession()
        shortcut.unregister()
        shortcutAvailable = true
        message = reason
        configureTimer()
    }

    func tick(uptime: TimeInterval = ProcessInfo.processInfo.systemUptime) {
        guard let run else { return }
        elapsed = max(0, Int(uptime - run.start))
        if let limit = run.length.seconds, elapsed >= limit {
            stop("Session complete.")
            return
        }
        guard desktop.isUnlocked else {
            stop("Session ended when your Mac locked.")
            return
        }
        guard !run.actions.isEmpty else { return }
        refreshAccess()
        guard hasAccess else {
            stop("Session ended because Accessibility access changed.")
            return
        }
        guard uptime >= nextActionAt else { return }
        guard desktop.isIdle else {
            message = "Waiting for five seconds of idle time."
            return
        }
        let action = run.actions[nextActionIndex]
        let didPerform = desktop.perform(action)
        nextActionIndex = (nextActionIndex + 1) % run.actions.count
        nextActionAt = uptime + run.interval
        if didPerform {
            message = "Last action · " + action.title
        } else {
            message = switch action {
            case .tabs: "Switch tabs needs a supported browser in front."
            case .apps: "Waiting for another visible app."
            case .click: "Click skipped. Move the pointer outside Deskdrift."
            default: "Action unavailable. Trying again next interval."
            }
        }
    }

    private func configureTimer() {
        guard connected && isRunning else {
            timer?.invalidate()
            timer = nil
            return
        }
        guard timer == nil else { return }
        let newTimer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.tick() }
        }
        newTimer.tolerance = 0.1
        RunLoop.main.add(newTimer, forMode: .common)
        timer = newTimer
    }
}
