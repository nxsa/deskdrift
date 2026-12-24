import CoreText
import SwiftUI

enum Palette {
    static let forest = Color(red: 24 / 255, green: 50 / 255, blue: 45 / 255)
    static let mint = Color(red: 0 / 255, green: 251 / 255, blue: 188 / 255)
    static let ink = Color(red: 18 / 255, green: 38 / 255, blue: 34 / 255)
    static let onForest = Color(red: 200 / 255, green: 206 / 255, blue: 205 / 255)
    static let controlPill = Color(red: 13 / 255, green: 28 / 255, blue: 25 / 255)
    static let line = Color.primary.opacity(0.11)
    static let panel = Color(nsColor: .controlBackgroundColor)
}

struct Dashboard: View {
    @Bindable var session: Session
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                SessionPanel(preferences: $session.preferences,
                             displaySeconds: session.displaySeconds,
                             elapsedSeconds: session.isRunning ? session.elapsed : nil) {
                    if session.isRunning { session.stop() } else { session.start() }
                }
                SessionSettings(session: session)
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
        .toolbar {
            ToolbarItem(placement: .principal) {
                HStack(spacing: 8) {
                    Image("DeskdriftLogo")
                        .renderingMode(.original)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 22, height: 22)
                        .accessibilityHidden(true)
                    Text("Deskdrift").font(.headline)
                    Circle().fill(session.isRunning ? Color.accentColor : .secondary.opacity(0.6))
                        .frame(width: 7, height: 7)
                    Text(session.isRunning ? "Running" : "Stopped")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 12)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

struct SessionPanel: View {
    @Environment(\.displayScale) private var displayScale
    @Binding var preferences: Preferences
    let displaySeconds: Int
    let elapsedSeconds: Int?
    let toggleSession: () -> Void

    private var running: Bool { elapsedSeconds != nil }

    var body: some View {
        // Two equal columns keep the controls in place as the timer changes width.
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 28) {
                Image("FigmaClockFace")
                    .renderingMode(.original)
                    .resizable()
                    .frame(width: 72, height: 72)
                    .overlay { SessionClock(elapsedSeconds: elapsedSeconds ?? 0) }
                    .accessibilityHidden(true)
                PanelText(text: clockText(displaySeconds, includingHours: true), style: .timer)
                    .accessibilityLabel(preferences.length == .unlimited ? "Elapsed time" : "Time remaining")
                    .accessibilityValue(Text(clockText(displaySeconds)))
            }
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)

            Group {
                if #available(macOS 26, *) {
                    GlassEffectContainer(spacing: 0) { controls }
                } else {
                    controls
                }
            }
            .frame(minWidth: 0, maxWidth: .infinity)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 24)
        .background(Palette.forest, in: SessionPanelShape())
    }

    private var controls: some View {
        VStack(spacing: 16) {
            SessionPickers(preferences: $preferences, running: running, compact: false)
            Button(action: toggleSession) {
                HStack(spacing: 8) {
                    Group {
                        if running {
                            Image(systemName: "stop.fill").font(.system(size: 15))
                        } else {
                            Image("FigmaPlay").renderingMode(.original).resizable()
                        }
                    }
                    .frame(width: 18, height: 18)
                    .accessibilityHidden(true)
                    PanelText(text: running ? "Stop session" : "Start session", style: .action)
                }
                .foregroundStyle(Palette.ink)
                .frame(maxWidth: .infinity)
                .frame(height: 48)
                // Keep the center of an odd-width button between pixels on 1x displays.
                .visualEffect { [displayScale] label, geometry in
                    let half = geometry.size.width * displayScale / 2
                    return label.offset(x: (half - half.rounded()) / displayScale)
                }
                .contentShape(Capsule())
            }
            .buttonStyle(SessionControlStyle(kind: .action))
            .accessibilityLabel(running ? "Stop session" : "Start session")
        }
    }
}

struct SessionPickers: View {
    @Binding var preferences: Preferences
    let running: Bool
    let compact: Bool

    var body: some View {
        let layout = compact ? AnyLayout(HStackLayout(spacing: 12)) : AnyLayout(VStackLayout(spacing: 16))
        layout {
            selector("Duration", value: preferences.length.title) {
                Picker("Duration", selection: $preferences.length) {
                    ForEach(SessionLength.allCases) { Text($0.title).tag($0) }
                }
            }
            .disabled(running)
            selector("Action interval", value: preferences.pace.title) {
                Picker("Action interval", selection: $preferences.pace) {
                    ForEach(Pace.allCases) { Text($0.title).tag($0) }
                }
            }
            .disabled(running || preferences.actions.isEmpty)
        }
    }

    private func selector<Options: View>(_ title: String, value: String,
                                         @ViewBuilder options: () -> Options) -> some View {
        Menu {
            options().labelsHidden().pickerStyle(.inline)
        } label: {
            HStack(spacing: 0) {
                if compact {
                    Text(value).font(.body).lineLimit(1).minimumScaleFactor(0.9)
                } else {
                    PanelText(text: value, style: .option)
                }
                Spacer(minLength: 6)
                Image("FigmaChevron")
                    .renderingMode(compact ? .template : .original)
                    .resizable()
                    .frame(width: compact ? 18 : 24, height: compact ? 18 : 24)
            }
            .padding(.horizontal, 12)
            .frame(height: compact ? 36 : 40)
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(SessionControlStyle(kind: compact ? .menuSelector : .selector))
        .accessibilityLabel(Text(title))
        .accessibilityValue(Text(value))
    }
}

struct SessionControlStyle: ButtonStyle {
    enum Kind { case selector, menuSelector, action }
    let kind: Kind
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @ViewBuilder
    func makeBody(configuration: Configuration) -> some View {
        let shape = Capsule(style: .circular)
        let label = configuration.label.opacity(isEnabled ? 1 : 0.75)
        if #available(macOS 26, *), !reduceTransparency {
            let glass: Glass = switch kind {
            case .action: .clear.tint(Palette.mint)
            case .selector: .clear.tint(Palette.controlPill.opacity(0.55))
            case .menuSelector: .regular
            }
            label
                .glassEffect(glass.interactive(isEnabled), in: shape)
                .background(kind == .action ? Palette.mint : Color.clear, in: shape)
        } else {
            let fill = switch kind {
            case .action: Palette.mint
            case .selector: Palette.controlPill
            case .menuSelector: Palette.panel
            }
            label
                .background(fill, in: shape)
                .opacity(configuration.isPressed ? 0.85 : 1)
        }
    }
}

// Keep SF Pro Text's original stroke weights and baselines inside macOS buttons and menus.
private struct PanelText: View {
    enum Style { case timer, option, action }
    let text: String
    let style: Style

    var body: some View {
        let size: CGFloat = style == .timer ? 60 : 16
        let font = NSFont(name: style == .option ? "SFProText-Regular" : "SFProText-Medium", size: size)
            ?? NSFont.systemFont(ofSize: size, weight: style == .option ? .regular : .medium)
        let color: Color = switch style {
        case .timer: .white
        case .option: Palette.onForest
        case .action: Palette.ink
        }
        let line = CTLineCreateWithAttributedString(NSAttributedString(string: text, attributes: [
            .font: font, .foregroundColor: NSColor(color), .tracking: style == .action ? -0.32 : 0
        ]))
        let width = ceil(CTLineGetTypographicBounds(line, nil, nil, nil))
        let center = (font.ascender + font.descender) / 2
        Canvas { context, bounds in
            let scale = min(1, bounds.width / max(1, width))
            context.withCGContext { cg in
                cg.setShouldSmoothFonts(false)
                cg.setShouldSubpixelPositionFonts(true)
                cg.setShouldSubpixelQuantizeFonts(false)
                cg.translateBy(x: 0, y: (bounds.height / 2 + center * scale).rounded())
                cg.scaleBy(x: scale, y: -scale)
                cg.textMatrix = .identity
                cg.textPosition = .zero
                CTLineDraw(line, cg)
            }
        }
        .frame(idealWidth: width, maxWidth: width)
        .frame(height: style == .timer ? 60 : 20)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(text))
    }
}

// Figma's 100% smoothing joins two cubic curves at 45° with no circular segment.
private struct SessionPanelShape: Shape {
    func path(in rect: CGRect) -> Path {
        let radius = min(24, min(rect.width, rect.height) / 4)
        let reach = 2 * radius
        let midpoint = radius * (1 - sqrt(0.5))
        let tangent = reach - radius * 2 * sqrt(2) / 3
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + reach, y: rect.minY))

        func corner(_ x: CGFloat, _ y: CGFloat, _ dx: CGFloat, _ dy: CGFloat) {
            func point(_ before: CGFloat, _ after: CGFloat = 0) -> CGPoint {
                CGPoint(x: x - dx * before - dy * after, y: y - dy * before + dx * after)
            }
            path.addLine(to: point(reach))
            path.addCurve(to: point(midpoint, midpoint),
                          control1: point(tangent), control2: point(2 * midpoint))
            path.addCurve(to: point(0, reach),
                          control1: point(0, 2 * midpoint), control2: point(0, tangent))
        }
        corner(rect.maxX, rect.minY, 1, 0)
        corner(rect.maxX, rect.maxY, 0, 1)
        corner(rect.minX, rect.maxY, -1, 0)
        corner(rect.minX, rect.minY, 0, -1)
        path.closeSubpath()
        return path
    }
}

struct SessionSettings: View {
    @Bindable var session: Session

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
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

struct SessionClock: View {
    let elapsedSeconds: Int

    var body: some View {
        Canvas { context, size in
            // Draw in the original 72-point coordinate space at both clock sizes.
            let scale = min(size.width, size.height) / 72
            context.scaleBy(x: scale, y: scale)
            let r: CGFloat = 36
            let center = CGPoint(x: r, y: r)
            func point(_ angle: Double, _ radius: CGFloat) -> CGPoint {
                CGPoint(x: center.x + cos(angle) * radius, y: center.y + sin(angle) * radius)
            }
            for tick in 0..<12 {
                let angle = Double(tick) * .pi / 6 - .pi / 2
                let major = tick.isMultiple(of: 3)
                var mark = Path()
                mark.move(to: point(angle, r - (major ? 10 : 8)))
                mark.addLine(to: point(angle, r - 4))
                context.stroke(mark, with: .color(Palette.forest.opacity(0.48)),
                               style: StrokeStyle(lineWidth: major ? 2 : 1.3, lineCap: .round))
            }
            let elapsed = Double(max(0, elapsedSeconds))
            let hourAngle = elapsed / 43_200 * 2 * .pi - .pi / 2
            let minuteAngle = elapsed / 3_600 * 2 * .pi - .pi / 2
            let secondAngle = elapsed.truncatingRemainder(dividingBy: 60) / 60 * 2 * .pi - .pi / 2
            func hand(_ angle: Double, length: CGFloat) -> Path {
                var path = Path()
                path.move(to: center)
                path.addLine(to: point(angle, length))
                return path
            }
            context.stroke(hand(hourAngle, length: 17), with: .color(Palette.forest),
                           style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
            context.stroke(hand(minuteAngle, length: 24), with: .color(Palette.forest),
                           style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
            context.stroke(hand(secondAngle, length: 28), with: .color(Palette.forest),
                           style: StrokeStyle(lineWidth: 1.3, lineCap: .round))
            context.fill(Path(ellipseIn: CGRect(x: center.x - 2.5, y: center.y - 2.5, width: 5, height: 5)),
                         with: .color(Palette.forest))
        }
    }
}

extension View {
    func panel() -> some View {
        background(Palette.panel)
            .clipShape(RoundedRectangle(cornerRadius: 11))
            .overlay { RoundedRectangle(cornerRadius: 11).strokeBorder(Palette.line, lineWidth: 1) }
    }
}
