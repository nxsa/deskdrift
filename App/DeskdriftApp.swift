import SwiftUI
import ApplicationServices

@main
struct DeskdriftApp: App {
    @NSApplicationDelegateAdaptor(DeskdriftDelegate.self) private var delegate

    var body: some Scene {
        Window("Deskdrift", id: "session") {
            Dashboard(session: delegate.session)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 662, height: 625)
        .windowResizability(.contentMinSize)
        .commands {
            CommandMenu("Session") {
                Button("Start Session") { delegate.session.start() }
                    .keyboardShortcut(.return, modifiers: .command)
                    .disabled(delegate.session.isRunning)
                Button("Stop Session") { delegate.session.stop() }
                    .disabled(!delegate.session.isRunning)
            }
        }
        MenuBarExtra {
            SessionMenu(session: delegate.session)
        } label: {
            Image(nsImage: menuBarIcon)
                .renderingMode(.template)
                .accessibilityLabel("Deskdrift")
        }
        .menuBarExtraStyle(.window)
    }

    private var menuBarIcon: NSImage {
        guard let image = NSImage(named: "DeskdriftLogo") else { return NSImage() }
        image.size = NSSize(width: 18, height: 18)
        image.isTemplate = true
        return image
    }
}

@MainActor
final class DeskdriftDelegate: NSObject, NSApplicationDelegate {
    let session = Session(desktop: MacDesktop())

    func applicationDidFinishLaunching(_ notification: Notification) {
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(desktopWentAway), name: NSWorkspace.willSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(desktopWentAway), name: NSWorkspace.screensDidSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(desktopWentAway), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(desktopWentAway), name: .init("com.apple.screenIsLocked"), object: nil
        )
        session.connect()
    }

    func applicationDidBecomeActive(_ notification: Notification) { session.refreshAccess() }
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    func applicationWillTerminate(_ notification: Notification) {
        NSWorkspace.shared.notificationCenter.removeObserver(self)
        DistributedNotificationCenter.default().removeObserver(self)
        session.disconnect()
    }

    @objc private func desktopWentAway(_ notification: Notification) {
        session.stop("Session ended when the desktop became unavailable.")
    }
}

struct SessionMenu: View {
    let session: Session
    @Environment(\.openWindow) private var openWindow
    @State private var settingsExpanded = false

    private var needsAccess: Bool {
        !session.hasAccess && !session.preferences.actions.isEmpty
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image("DeskdriftLogo").resizable().scaledToFit().frame(width: 17, height: 17)
                Text("Deskdrift").font(.headline)
                if session.isRunning {
                    Circle().fill(Color.green).frame(width: 6, height: 6)
                        .accessibilityHidden(true)
                    Text("Running").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Menu {
                    Button("Open Deskdrift") { showWindow() }
                    Button("Quit Deskdrift") { NSApp.terminate(nil) }
                } label: {
                    Image(systemName: "ellipsis").frame(width: 26, height: 26)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .accessibilityLabel("Deskdrift options")
            }
            HStack(spacing: 12) {
                SessionClock(elapsedSeconds: session.elapsed)
                    .frame(width: 44, height: 44)
                    .background { Image("FigmaClockFace").renderingMode(.original).resizable() }
                    .overlay { Circle().strokeBorder(Palette.line) }
                    .accessibilityHidden(true)
                Text(clockText(session.displaySeconds))
                    .font(.system(size: 36, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .accessibilityLabel(session.displayLength == .unlimited ? "Elapsed time" : "Time remaining")
                    .accessibilityValue(Text(clockText(session.displaySeconds)))
                Spacer(minLength: 0)
                Button {
                    if session.isRunning { session.stop() } else { session.start() }
                } label: {
                    Label(session.isRunning ? "Stop session" : "Start session",
                          systemImage: session.isRunning ? "stop.fill" : "play.fill")
                        .font(.headline)
                        .foregroundStyle(Palette.ink)
                        .frame(width: 144, height: 40)
                        .contentShape(Capsule())
                }
                .buttonStyle(SessionControlStyle(kind: .action))
            }
            if session.isRunning {
                DisclosureGroup("Session settings", isExpanded: $settingsExpanded) {
                    MenuSessionSettings(session: session)
                        .padding(.top, 10)
                }
            } else {
                MenuSessionSettings(session: session)
            }
            if needsAccess || !session.message.isEmpty {
                Divider()
                HStack(spacing: 8) {
                    if needsAccess {
                        Image(systemName: "accessibility").accessibilityHidden(true)
                    }
                    Text(session.message.isEmpty ? "Desktop actions need Accessibility access." : session.message)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if needsAccess {
                        Spacer(minLength: 0)
                        Button("Open Settings") { AccessibilitySettings.open() }
                            .controlSize(.small)
                    }
                }
            }
        }
        .padding(18)
        .frame(width: 400)
        .fixedSize(horizontal: false, vertical: true)
        .onAppear {
            settingsExpanded = false
            session.refreshAccess()
        }
        .onChange(of: session.isRunning) { settingsExpanded = false }
    }

    private func showWindow() {
        openWindow(id: "session")
        NSApp.activate()
    }
}

private struct MenuSessionSettings: View {
    @Bindable var session: Session
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 20), count: 2)

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            SessionPickers(preferences: $session.preferences, running: session.isRunning, compact: true)
            Divider()
            Text("Desktop actions").font(.subheadline.weight(.semibold))
            LazyVGrid(columns: columns, alignment: .leading, spacing: 12) {
                ForEach(DesktopAction.allCases) { action in
                    Toggle(isOn: Binding(
                        get: { session.preferences.actions.contains(action) },
                        set: { on in
                            if on { session.preferences.actions.insert(action) }
                            else { session.preferences.actions.remove(action) }
                        }
                    )) {
                        HStack(spacing: 6) {
                            Image(systemName: action.symbol)
                                .frame(width: 16)
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                            Text(action.title)
                                .font(.system(size: 12))
                                .lineLimit(1)
                                .minimumScaleFactor(0.9)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .help(action.detail)
                    .accessibilityHint(action.detail)
                }
            }
            .disabled(session.isRunning)
        }
    }
}

func clockText(_ seconds: Int, includingHours: Bool = false) -> String {
    let minutes = seconds / 60
    if includingHours || minutes >= 60 { return String(format: "%d:%02d:%02d", minutes / 60, minutes % 60, seconds % 60) }
    return String(format: "%02d:%02d", minutes, seconds % 60)
}

@MainActor
enum AccessibilitySettings {
    private static var requested = false

    static func open() {
        if !requested {
            requested = true
            // The SDK exports this key as a mutable C global.
            let options = ["AXTrustedCheckOptionPrompt": true]
            _ = AXIsProcessTrustedWithOptions(options as CFDictionary)
        }
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility") {
            NSWorkspace.shared.open(url)
        }
    }
}
