import CoreGraphics
import Foundation

struct PointerGlide {
    let start: CGPoint
    let end: CGPoint
    let duration: TimeInterval
    private let reduceMotion: Bool
    private let control: CGPoint

    init?(from start: CGPoint, in display: CGRect, reduceMotion: Bool = false,
          using random: inout some RandomNumberGenerator) {
        guard display.contains(start), display.width > 4, display.height > 4 else { return nil }
        let bounds = display.insetBy(dx: 2, dy: 2)
        func inside(_ point: CGPoint) -> CGPoint {
            CGPoint(x: min(max(point.x, bounds.minX), bounds.maxX),
                    y: min(max(point.y, bounds.minY), bounds.maxY))
        }

        let anchor = inside(start)
        let reach = reduceMotion
            ? min(90, min(bounds.width, bounds.height) * 0.12)
            : min(210, min(bounds.width, bounds.height) * 0.24)
        let distance = CGFloat.random(in: (reach * 0.35)...reach, using: &random)
        let angle = CGFloat.random(in: 0..<(2 * .pi), using: &random)
        var dx = cos(angle) * distance
        var dy = sin(angle) * distance
        // Turn an outward direction inward at an edge so the glide keeps its full length.
        if !(bounds.minX...bounds.maxX).contains(anchor.x + dx) { dx = -dx }
        if !(bounds.minY...bounds.maxY).contains(anchor.y + dy) { dy = -dy }
        let end = CGPoint(x: anchor.x + dx, y: anchor.y + dy)
        self.start = start
        self.end = end
        self.reduceMotion = reduceMotion
        if reduceMotion {
            control = CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
            duration = 0.32 + hypot(end.x - start.x, end.y - start.y) / 500
        } else {
            let bend = CGFloat.random(in: 0.10...0.22, using: &random) * (Bool.random(using: &random) ? 1 : -1)
            control = inside(CGPoint(x: (start.x + end.x) / 2 - (end.y - start.y) * bend,
                                     y: (start.y + end.y) / 2 + (end.x - start.x) * bend))
            duration = 0.45 + hypot(end.x - start.x, end.y - start.y) / 255
        }
    }

    func point(at progress: Double) -> CGPoint {
        let t = CGFloat(min(max(progress, 0), 1))
        // Normal motion peaks earlier, leaving a longer, gentler deceleration at the destination.
        // Reduced motion uses symmetric easing on a shorter, straight path.
        let u = reduceMotion ? t * t * (3 - 2 * t) : 6 * t * t - 8 * t * t * t + 3 * t * t * t * t
        let v = 1 - u
        return CGPoint(x: v * v * start.x + 2 * v * u * control.x + u * u * end.x,
                       y: v * v * start.y + 2 * v * u * control.y + u * u * end.y)
    }
}
