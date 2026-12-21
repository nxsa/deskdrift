import CoreGraphics
import Foundation
import Testing

private struct SeededRandom: RandomNumberGenerator {
    var state: UInt64 = 42
    mutating func next() -> UInt64 {
        state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
        return state
    }
}

@MainActor
struct PointerGlideTests {
    private let display = CGRect(x: -1440, y: -180, width: 1440, height: 900)
    private var center: CGPoint { CGPoint(x: display.midX, y: display.midY) }

    @Test func choosesNearbyPointsInAllFourQuadrantsAndEasesAlongACurve() throws {
        var random = SeededRandom()
        var quadrants = Set<String>()
        for _ in 0..<32 {
            let glide = try #require(PointerGlide(from: center, in: display, using: &random))
            let dx = glide.end.x - center.x
            let dy = glide.end.y - center.y
            quadrants.insert((dx < 0 ? "left" : "right") + (dy < 0 ? "Up" : "Down"))
            #expect((73...211).contains(hypot(dx, dy)))
            #expect(glide.point(at: 0) == center)
            #expect(glide.point(at: 1) == glide.end)

            let middle = glide.point(at: 0.5)
            // A nonzero cross product puts the midpoint off the straight line to the destination.
            #expect(abs(dx * (middle.y - center.y) - dy * (middle.x - center.x)) > 1)
            func travel(_ a: Double, _ b: Double) -> CGFloat {
                let p = glide.point(at: a), q = glide.point(at: b)
                return hypot(q.x - p.x, q.y - p.y)
            }
            #expect(travel(0, 0.05) < travel(0.45, 0.50) / 4)
            #expect(travel(0.95, 1) < travel(0.50, 0.55) / 4)
        }
        #expect(quadrants == ["leftUp", "leftDown", "rightUp", "rightDown"])
    }

    @Test func glidesFromDisplayEdgesStayOnThatScreen() throws {
        var random = SeededRandom()
        for x in [display.minX, display.midX, display.maxX - 1] {
            for y in [display.minY, display.midY, display.maxY - 1] {
                let start = CGPoint(x: x, y: y)
                for _ in 0..<12 {
                    let glide = try #require(PointerGlide(from: start, in: display, using: &random))
                    #expect((0...40).allSatisfy { display.contains(glide.point(at: Double($0) / 40)) })
                    #expect(hypot(glide.end.x - start.x, glide.end.y - start.y) > 60)
                }
            }
        }
        #expect(PointerGlide(from: center, in: .zero, using: &random) == nil)
    }

    @Test func quartzPostsIntermediateFramesAndReachesTheDestination() async throws {
        var random = SeededRandom()
        let glide = try #require(PointerGlide(from: center, in: display, using: &random))
        var points: [CGPoint] = []
        let mac = MacDesktop { event, _ in
            #expect(event.type == .mouseMoved)
            points.append(event.location)
        }
        await mac.glidePointer(along: glide, while: { true }).value
        #expect(points.count > 4)
        #expect(points.first != glide.end)
        #expect(points.last == glide.end)
        #expect(Set(points.map(\.x)).count > 4)
        #expect(Set(points.map(\.y)).count > 4)
    }

    @Test(arguments: [false, true]) func interruptionLeavesPointerAtItsLastFrame(stopSession: Bool) async throws {
        var random = SeededRandom()
        let glide = try #require(PointerGlide(from: center, in: display, using: &random))
        var points: [CGPoint] = []
        var idle = true
        var interrupt: () -> Void = {}
        let mac = MacDesktop { event, _ in
            points.append(event.location)
            if points.count == 3 { interrupt() }
        }
        interrupt = { [weak mac] in
            if stopSession { mac?.endSession() } else { idle = false }
        }
        await mac.glidePointer(along: glide, while: { idle }).value
        #expect(points.count == 3)
        #expect(points.last != glide.end)
    }
}
