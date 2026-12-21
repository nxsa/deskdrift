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
        .defaultSize(width: 620, height: 625)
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

    }
}

@MainActor
final class DeskdriftDelegate: NSObject, NSApplicationDelegate {
    let session = Session(desktop: MacDesktop())
    private var statusItem: NSStatusItem?
    private let statusPopover = NSPopover()

    func applicationDidFinishLaunching(_ notification: Notification) {
        installStatusItem()
        let center = NSWorkspace.shared.notificationCenter
        center.addObserver(self, selector: #selector(desktopWentAway), name: NSWorkspace.willSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(desktopWentAway), name: NSWorkspace.screensDidSleepNotification, object: nil)
        center.addObserver(self, selector: #selector(desktopWentAway), name: NSWorkspace.sessionDidResignActiveNotification, object: nil)
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(desktopWentAway), name: .init("com.apple.screenIsLocked"), object: nil
        )
        session.connect()
    }

    private func installStatusItem() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        guard let button = item.button, let image = NSImage(named: "DeskdriftLogo") else { return }
        image.size = NSSize(width: 18, height: 18)
        image.isTemplate = true
        button.image = image
        button.imageScaling = .scaleProportionallyDown
        button.toolTip = "Deskdrift"
        button.target = self
        button.action = #selector(toggleStatusPopover)
        statusPopover.behavior = .transient
        statusPopover.animates = true
        statusPopover.contentSize = NSSize(width: 414, height: 510)
        statusPopover.contentViewController = NSHostingController(rootView: SessionMenu(session: session))
        statusItem = item
    }

    @objc private func toggleStatusPopover() {
        guard let button = statusItem?.button else { return }
        if statusPopover.isShown {
            statusPopover.performClose(nil)
        } else {
            NSApp.activate()
            statusPopover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            statusPopover.contentViewController?.view.window?.orderFrontRegardless()
        }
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

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(spacing: 8) {
                Image("DeskdriftLogo").resizable().scaledToFit().frame(width: 17, height: 17)
                Text("Deskdrift").font(.headline)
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
                Text(clockText(session.displaySeconds))
                    .font(.system(size: 27, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Spacer()
                Button {
                    if session.isRunning { session.stop() } else { session.start() }
                } label: {
                    Label(session.isRunning ? "Stop session" : "Start session",
                          systemImage: session.isRunning ? "stop.fill" : "play.fill")
                        .font(.headline)
                        .padding(.horizontal, 15).padding(.vertical, 9)
                        .foregroundStyle(Palette.forest)
                        .background(Palette.mint, in: Capsule())
                }
                .buttonStyle(.plain)
            }
            MenuSessionSettings(session: session)
            Divider()
            HStack {
                Text(session.isRunning ? session.message : "Ready when you are")
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .accessibilityLabel(session.isRunning ? session.message : "Ready when you are")
                Spacer(minLength: 4)
                Button("Open app") { showWindow() }
                    .controlSize(.small)
                    .buttonStyle(.plain)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(16)
        .frame(width: 382)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
        .overlay { RoundedRectangle(cornerRadius: 20).strokeBorder(Palette.line) }
        .onAppear { session.refreshAccess() }
    }

    private func showWindow() {
        openWindow(id: "session")
        NSApp.activate()
    }
}

private struct MenuSessionSettings: View {
    @Bindable var session: Session
    private let columns = [GridItem(.flexible(), spacing: 17), GridItem(.flexible(), spacing: 17)]

    private func label(for action: DesktopAction) -> String {
        switch action {
        case .move: "Move"
        case .scroll: "Scroll"
        case .shift: "Shift"
        case .click: "Click"
        case .tabs: "Tabs"
        case .apps: "Apps"
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                settingPicker("Duration", symbol: "hourglass", selection: $session.preferences.length) {
                    ForEach(SessionLength.allCases) { Text($0.title).tag($0) }
                }
                settingPicker("Interval", symbol: "metronome", selection: $session.preferences.pace) {
                    ForEach(Pace.allCases) { Text($0.title).tag($0) }
                }
                .disabled(session.preferences.actions.isEmpty)
            }
            .disabled(session.isRunning)
            Divider()
            Text("Desktop actions").font(.subheadline.weight(.semibold))
            LazyVGrid(columns: columns, alignment: .leading, spacing: 10) {
                ForEach(DesktopAction.allCases) { action in
                    Toggle(isOn: Binding(
                        get: { session.preferences.actions.contains(action) },
                        set: { on in
                            if on { session.preferences.actions.insert(action) }
                            else { session.preferences.actions.remove(action) }
                        }
                    )) {
                        Label(label(for: action), systemImage: action.symbol)
                            .labelStyle(.titleAndIcon)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .help(action.detail)
                    .accessibilityHint(action.detail)
                }
            }
            .disabled(session.isRunning)
            if !session.hasAccess && !session.preferences.actions.isEmpty {
                HStack(spacing: 7) {
                    Image(systemName: "accessibility")
                    Text("Allow desktop actions in Accessibility settings.")
                        .lineLimit(1).minimumScaleFactor(0.8)
                    Spacer(minLength: 0)
                    Button("Settings") { AccessibilitySettings.open() }.buttonStyle(.plain)
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
        }
    }

    private func settingPicker<Value: Hashable, Content: View>(
        _ title: String,
        symbol: String,
        selection: Binding<Value>,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: symbol).font(.caption).foregroundStyle(.secondary)
            Picker(title, selection: selection, content: content)
                .labelsHidden()
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

func clockText(_ seconds: Int) -> String {
    let minutes = seconds / 60
    if minutes >= 60 { return String(format: "%d:%02d:%02d", minutes / 60, minutes % 60, seconds % 60) }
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
