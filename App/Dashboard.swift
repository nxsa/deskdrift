import SwiftUI

enum Palette {
    static let forest = Color(red: 0.094, green: 0.195, blue: 0.174)
    static let mint = Color(red: 0.42, green: 0.97, blue: 0.76)
    static let line = Color.primary.opacity(0.11)
    static let panel = Color(nsColor: .controlBackgroundColor)
}

struct Dashboard: View {
    let session: Session
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(spacing: 9) {
                    Image("DeskdriftLogo")
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 32, height: 32)
                        .accessibilityLabel("Deskdrift")
                    Spacer()
                    Circle().fill(session.isRunning ? Color.accentColor : .secondary.opacity(0.6))
                        .frame(width: 7, height: 7)
                    Text(session.isRunning ? "Running" : "Stopped")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                SessionView(session: session)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 20)
            .frame(maxWidth: 720)
            .frame(maxWidth: .infinity)
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            HStack(spacing: 8) {
                if session.shortcutAvailable {
                    Label("Stop from any app", systemImage: "keyboard")
                    Text("⌃ ⌥ ⌘ .")
                        .fontDesign(.monospaced)
                        .accessibilityLabel("Control Option Command Period")
                } else {
                    Label("Stop from the menu bar", systemImage: "timer")
                }
                Spacer()
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .background(Color(nsColor: .windowBackgroundColor))
            .overlay(alignment: .top) { Divider() }
        }
        .frame(minWidth: 510, minHeight: 490)
    }
}

private struct SessionView: View {
    @Bindable var session: Session

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 16) {
                SessionDial(progress: session.progress)
                    .frame(width: 64, height: 64)
                VStack(alignment: .leading, spacing: 1) {
                    Text(session.displayLength == .unlimited ? "Elapsed time" :
                            (session.isRunning ? "Time remaining" : "Session timer"))
                        .font(.callout)
                        .foregroundStyle(.white.opacity(0.76))
                    Text(clockText(session.displaySeconds))
                        .font(.system(size: 39, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 4)
                Button {
                    if session.isRunning { session.stop() } else { session.start() }
                } label: {
                    Label(session.isRunning ? "Stop session" : "Start session",
                          systemImage: session.isRunning ? "stop.fill" : "play.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .padding(.horizontal, 13)
                        .frame(height: 33)
                        .foregroundStyle(Palette.forest)
                        .background(Palette.mint, in: RoundedRectangle(cornerRadius: 8))
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .frame(maxWidth: .infinity, minHeight: 110)
            .foregroundStyle(.white)
            .background(Palette.forest, in: RoundedRectangle(cornerRadius: 15))

            SessionSettings(session: session)
        }
    }
}

struct SessionSettings: View {
    @Bindable var session: Session

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 15) {
                option("Duration", symbol: "hourglass") {
                    Picker("Duration", selection: $session.preferences.length) {
                        ForEach(SessionLength.allCases) { Text($0.title).tag($0) }
                    }
                }
                Divider().frame(height: 32)
                option("Action interval", symbol: "metronome") {
                    Picker("Action interval", selection: $session.preferences.pace) {
                        ForEach(Pace.allCases) { Text($0.title).tag($0) }
                    }
                    .disabled(session.preferences.actions.isEmpty)
                }
            }
            .padding(13)
            .panel()
            .disabled(session.isRunning)

            VStack(alignment: .leading, spacing: 9) {
                Text("Desktop actions").font(.headline)
                Grid(horizontalSpacing: 1, verticalSpacing: 1) {
                    actionRow(.move, .scroll)
                    actionRow(.shift, .click)
                    actionRow(.tabs, .apps)
                }
                .background(Palette.line)
                .panel()
                .disabled(session.isRunning)
                Text(session.preferences.actions.isEmpty
                     ? "This session will keep your Mac awake."
                     : "Your Mac stays awake. Actions take turns after five seconds of idle time.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if !session.hasAccess && !session.preferences.actions.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "accessibility").font(.title3).foregroundStyle(Color.accentColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Accessibility access").fontWeight(.medium)
                        Text("Allow Deskdrift to use desktop actions.").font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 4)
                    Button("Open Settings") { AccessibilitySettings.open() }
                }
                .padding(12)
                .panel()
            }
            if !session.message.isEmpty {
                Text(session.message)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Session status. " + session.message)
            }
        }
    }

    private func option<Content: View>(_ title: String, symbol: String,
                                       @ViewBuilder picker: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Label(title, systemImage: symbol).font(.caption).foregroundStyle(.secondary)
            picker().labelsHidden().frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func actionRow(_ first: DesktopAction, _ second: DesktopAction) -> some View {
        GridRow {
            actionToggle(first)
            actionToggle(second)
        }
    }

    private func actionToggle(_ action: DesktopAction) -> some View {
        Toggle(isOn: Binding(
            get: { session.preferences.actions.contains(action) },
            set: { on in
                if on { session.preferences.actions.insert(action) }
                else { session.preferences.actions.remove(action) }
            }
        )) {
            Label {
                Text(action.title)
            } icon: {
                Image(systemName: action.symbol)
                    .frame(width: 17)
                    .foregroundStyle(session.preferences.actions.contains(action) ? Color.accentColor : .secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .toggleStyle(.switch)
        .controlSize(.small)
        .padding(.horizontal, 13)
        .frame(maxWidth: .infinity, minHeight: 41)
        .background(Palette.panel)
        .help(action.detail)
        .accessibilityHint(action.detail)
    }
}

private struct SessionDial: View {
    let progress: Double

    var body: some View {
        Canvas { context, size in
            let r = size.width / 2
            let center = CGPoint(x: r, y: size.height / 2)
            func point(_ angle: Double, _ radius: CGFloat) -> CGPoint {
                CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            }
            for tick in 0..<36 {
                let a = Double(tick) * .pi / 18 - .pi / 2
                let major = tick.isMultiple(of: 3)
                var mark = Path()
                mark.move(to: point(a, r - (major ? 7 : 4)))
                mark.addLine(to: point(a, r - 1))
                context.stroke(mark, with: .color(Palette.mint.opacity(major ? 0.9 : 0.36)), lineWidth: major ? 1.8 : 1)
            }
            let angle = progress * .pi * 2 - .pi / 2
            var hand = Path()
            hand.move(to: center)
            hand.addLine(to: point(angle, r * 0.63))
            context.stroke(hand, with: .color(Palette.mint), style: StrokeStyle(lineWidth: 3, lineCap: .round))
            context.fill(Path(ellipseIn: CGRect(x: center.x - 3.5, y: center.y - 3.5, width: 7, height: 7)),
                         with: .color(Palette.mint))
        }
        .accessibilityHidden(true)
    }
}

extension View {
    func panel() -> some View {
        background(Palette.panel)
            .clipShape(RoundedRectangle(cornerRadius: 11))
            .overlay { RoundedRectangle(cornerRadius: 11).strokeBorder(Palette.line, lineWidth: 1) }
    }
}
