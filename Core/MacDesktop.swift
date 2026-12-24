import AppKit
import ApplicationServices
import Carbon.HIToolbox

@MainActor
protocol DesktopDriving {
    var hasAccess: Bool { get }
    var isUnlocked: Bool { get }
    var isIdle: Bool { get }
    func beginSession()
    func endSession()
    func perform(_ action: DesktopAction) -> Bool
}

@MainActor
final class MacDesktop: DesktopDriving {
    private let source = CGEventSource(stateID: .combinedSessionState)
    private let post: (CGEvent, pid_t?) -> Void
    private var powerAssertion: (any NSObjectProtocol)?
    private var pointerTask: Task<Void, Never>?
    private var scrollDown = true
    private let browsers: Set<String> = [
        "com.apple.Safari", "com.apple.SafariTechnologyPreview",
        "com.google.Chrome", "com.google.Chrome.beta", "com.google.Chrome.canary",
        "org.chromium.Chromium", "org.mozilla.firefox", "org.mozilla.firefoxdeveloperedition",
        "com.microsoft.edgemac", "com.brave.Browser", "com.vivaldi.Vivaldi",
        "com.operasoftware.Opera", "company.thebrowser.Browser", "app.zen-browser.zen",
    ]

    init(post: @escaping (CGEvent, pid_t?) -> Void = { event, target in
        if let target { event.postToPid(target) }
        else { event.post(tap: .cgSessionEventTap) }
    }) {
        self.post = post
        source?.localEventsSuppressionInterval = 0
    }

    var hasAccess: Bool { AXIsProcessTrusted() }

    var isUnlocked: Bool {
        guard let session = CGSessionCopyCurrentDictionary() as? [String: Any] else { return false }
        return session[kCGSessionOnConsoleKey as String] as? Bool == true
            && session["CGSSessionScreenIsLocked"] as? Bool != true
    }

    var isIdle: Bool {
        // The HID table contains hardware input. No key values, clicks or text are recorded.
        let idle = CGEventSource.secondsSinceLastEventType(
            .hidSystemState, eventType: CGEventType(rawValue: UInt32.max)!
        )
        let modifiers: CGEventFlags = [.maskCommand, .maskShift, .maskAlternate, .maskControl, .maskSecondaryFn]
        return idle >= 5
            && CGEventSource.flagsState(.hidSystemState).intersection(modifiers).isEmpty
            && !CGEventSource.buttonState(.hidSystemState, button: .left)
            && !CGEventSource.buttonState(.hidSystemState, button: .right)
            && !CGEventSource.buttonState(.hidSystemState, button: .center)
    }

    func beginSession() {
        guard powerAssertion == nil else { return }
        powerAssertion = ProcessInfo.processInfo.beginActivity(
            options: [.idleSystemSleepDisabled, .idleDisplaySleepDisabled],
            reason: "Deskdrift session"
        )
    }

    func endSession() {
        pointerTask?.cancel()
        pointerTask = nil
        guard let powerAssertion else { return }
        ProcessInfo.processInfo.endActivity(powerAssertion)
        self.powerAssertion = nil
    }

    func perform(_ action: DesktopAction) -> Bool {
        switch action {
        case .move:
            return movePointer()
        case .click:
            return clickPointer()
        case .scroll:
            guard let event = CGEvent(scrollWheelEvent2Source: source, units: .line, wheelCount: 1,
                                      wheel1: scrollDown ? -3 : 3, wheel2: 0, wheel3: 0) else { return false }
            post(event, nil)
            scrollDown.toggle()
            return true
        case .shift:
            return sendKey(CGKeyCode(kVK_Shift), flags: .maskShift, modifierOnly: true)
        case .tabs:
            guard let front = NSWorkspace.shared.frontmostApplication,
                  let id = front.bundleIdentifier, browsers.contains(id) else { return false }
            return sendKey(CGKeyCode(kVK_Tab), flags: .maskControl, to: front.processIdentifier)
        case .apps:
            return switchApplication()
        }
    }

    private func movePointer() -> Bool {
        guard let point = CGEvent(source: nil)?.location else { return false }
        var display: CGDirectDisplayID = 0
        var count: UInt32 = 0
        guard CGGetDisplaysWithPoint(point, 1, &display, &count) == .success, count > 0 else { return false }
        let bounds = CGDisplayBounds(display)
        var random = SystemRandomNumberGenerator()
        guard let glide = PointerGlide(from: point, in: bounds,
                                       reduceMotion: NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
                                       using: &random) else { return false }
        glidePointer(along: glide) { [weak self] in
            guard let self else { return false }
            return self.isIdle && self.hasAccess && self.isUnlocked && CGDisplayBounds(display) == bounds
        }
        return true
    }

    @discardableResult
    func glidePointer(along glide: PointerGlide, while canContinue: @escaping () -> Bool) -> Task<Void, Never> {
        pointerTask?.cancel()
        let task = Task { @MainActor [weak self] in
            let started = ProcessInfo.processInfo.systemUptime
            while !Task.isCancelled {
                do { try await Task.sleep(for: .seconds(1.0 / 60)) } catch { return }
                guard !Task.isCancelled, let self, canContinue() else { return }
                let progress = (ProcessInfo.processInfo.systemUptime - started) / glide.duration
                guard let event = CGEvent(mouseEventSource: self.source, mouseType: .mouseMoved,
                                          mouseCursorPosition: glide.point(at: progress), mouseButton: .left)
                else { return }
                self.post(event, nil)
                if progress >= 1 { return }
            }
        }
        pointerTask = task
        return task
    }

    private func clickPointer() -> Bool {
        // Avoid clicking our own controls when the pointer is left over the Start button.
        let window = NSWindow.windowNumber(at: NSEvent.mouseLocation, belowWindowWithWindowNumber: 0)
        guard !NSApp.windows.contains(where: { $0.windowNumber == window }),
              let point = CGEvent(source: nil)?.location,
              let down = CGEvent(mouseEventSource: source, mouseType: .leftMouseDown,
                                 mouseCursorPosition: point, mouseButton: .left),
              let up = CGEvent(mouseEventSource: source, mouseType: .leftMouseUp,
                               mouseCursorPosition: point, mouseButton: .left) else { return false }
        for event in [down, up] {
            event.setIntegerValueField(.mouseEventClickState, value: 1)
            post(event, nil)
        }
        return true
    }

    private func sendKey(_ key: CGKeyCode, flags: CGEventFlags, modifierOnly: Bool = false,
                         to pid: pid_t? = nil) -> Bool {
        guard let down = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: true),
              let up = CGEvent(keyboardEventSource: source, virtualKey: key, keyDown: false) else { return false }
        down.flags = flags
        up.flags = modifierOnly ? [] : flags
        if modifierOnly {
            down.type = .flagsChanged
            up.type = .flagsChanged
        }
        for event in [down, up] { post(event, pid) }
        return true
    }

    private func switchApplication() -> Bool {
        let workspace = NSWorkspace.shared
        let apps = workspace.runningApplications.filter {
            $0.activationPolicy == .regular && !$0.isHidden && !$0.isTerminated
                && $0.processIdentifier != ProcessInfo.processInfo.processIdentifier
        }.sorted { $0.processIdentifier < $1.processIdentifier }
        guard !apps.isEmpty else { return false }
        let current = apps.firstIndex { $0.processIdentifier == workspace.frontmostApplication?.processIdentifier }
        let next = apps[((current ?? -1) + 1) % apps.count]
        guard !next.isActive else { return false }
        let element = AXUIElementCreateApplication(next.processIdentifier)
        AXUIElementSetMessagingTimeout(element, 0.3)
        return AXUIElementSetAttributeValue(element, kAXFrontmostAttribute as CFString, kCFBooleanTrue) == .success
    }
}
