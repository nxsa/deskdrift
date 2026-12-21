import Foundation

enum DesktopAction: String, Codable, CaseIterable, Identifiable {
    case move, scroll, shift, click, tabs, apps
    var id: Self { self }

    var title: String {
        switch self {
        case .move: "Move pointer"
        case .scroll: "Scroll"
        case .shift: "Tap Shift"
        case .click: "Click pointer"
        case .tabs: "Switch tabs"
        case .apps: "Switch apps"
        }
    }

    var symbol: String {
        switch self {
        case .move: "cursorarrow"
        case .scroll: "arrow.up.and.down"
        case .shift: "shift"
        case .click: "cursorarrow.click"
        case .tabs: "macwindow.on.rectangle"
        case .apps: "square.on.square"
        }
    }

    var detail: String {
        switch self {
        case .move: "Glide to a random nearby point on this display. Moving your mouse interrupts the glide."
        case .scroll: "Scroll three lines, alternating down and up."
        case .shift: "Press and release the Shift key."
        case .click: "Single-click at the pointer’s current position."
        case .tabs: "Advance one tab when a supported browser is in front."
        case .apps: "Bring the next visible, open app to the front."
        }
    }
}

enum Pace: Int, Codable, CaseIterable, Identifiable {
    case frequent = 10, steady = 30, gentle = 60
    var id: Self { self }
    var title: String { "Every \(rawValue) seconds" }
}

enum SessionLength: Int, Codable, CaseIterable, Identifiable {
    case five = 5, fifteen = 15, thirty = 30, sixty = 60, unlimited = 0
    var id: Self { self }
    var seconds: Int? { self == .unlimited ? nil : rawValue * 60 }
    var title: String { self == .unlimited ? "Until stopped" : "\(rawValue) minutes" }
}

struct Preferences: Codable, Equatable {
    var actions: Set<DesktopAction> = [.move]
    var pace = Pace.steady
    var length = SessionLength.fifteen
}
