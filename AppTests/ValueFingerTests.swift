import CoreGraphics
import Testing

@testable import ShedLight

/// Checks what a finger on the bar of a value means.
@Suite("Finger on a value")
struct ValueFingerTests {
    /// Moves a finger that came down at the time 0 to some places, one every hundredth of a second.
    private func finger(isUpright: Bool, along ways: [CGSize]) -> ValueFinger {
        var finger: ValueFinger = .init(at: 0, isUpright: isUpright, reach: ValueFinger.usualReach)
        for (index, way): (Int, CGSize) in ways.enumerated() {
            finger.move(by: way, at: Double(index) / 100)
        }
        return finger
    }

    /// Moves a finger that came down at the time 0 along a lying bar, to each place at its time.
    private func finger(at places: [(way: Double, time: Double)]) -> ValueFinger {
        var finger: ValueFinger = .init(at: 0, isUpright: false, reach: ValueFinger.usualReach)
        for place: (way: Double, time: Double) in places {
            finger.move(by: CGSize(width: place.way, height: 0), at: place.time)
        }
        return finger
    }

    @Test("[SR-611a0a/AK-w130] counts from where the movement began, to the right or up")
    func countsAlongBar() {
        #expect(finger(isUpright: false, along: [.zero, CGSize(width: 6, height: 2)]).way == 0)
        #expect(
            finger(isUpright: false, along: [CGSize(width: 6, height: 2), CGSize(width: 56, height: 80)]).way
                == 50
        )
        #expect(
            finger(isUpright: true, along: [CGSize(width: 2, height: 7), CGSize(width: 80, height: -44)]).way
                == 50
        )
    }

    @Test("[SR-611a0a/AK-w130] counts the same way however fast the finger starts", arguments: [-1.0, 1])
    func countsFastStart(side: Double) {
        let slow: ValueFinger = finger(at: [(side * 6, 0), (side * 28, 0.1), (side * 84, 0.2)])
        let fast: ValueFinger = finger(at: [(side * 28, 0), (side * 84, 0.01)])

        #expect(fast.way == side * 78)
        #expect(fast.way == slow.way)
    }

    @Test("[SR-611a0a/AK-w130] begins without a jump on a page that scrolls")
    func countsLateStart() {
        var finger: ValueFinger = .init(at: 0, isUpright: false, reach: 10)
        finger.move(by: CGSize(width: 10, height: 0), at: 0.1)
        #expect(finger.way == 0)

        finger.move(by: CGSize(width: 4, height: 0), at: 0.2)
        #expect(finger.way == -6)
    }

    @Test("[SR-611a0a/AK-hb9t] [SR-fa2c37/AK-vztg] changes nothing if the finger first moves across the bar")
    func ignoresOtherDirection() {
        let upright: ValueFinger = finger(
            isUpright: true,
            along: [CGSize(width: 9, height: 4), CGSize(width: 9, height: 90), CGSize(width: 0, height: -90)]
        )
        let lying: ValueFinger = finger(
            isUpright: false,
            along: [CGSize(width: 4, height: -9), CGSize(width: 90, height: -9)]
        )

        #expect(upright.way == nil && upright.lastWay(at: 0.1) == nil && !upright.isTap(at: 0.1))
        #expect(lying.way == nil && lying.lastWay(at: 0.1) == nil && !lying.isTap(at: 0.1))
    }

    @Test("[SR-611a0a/AK-h4tx] knows a tap from a look at the value")
    func knowsTap() {
        let resting: ValueFinger = finger(at: [(0, 0), (2, 0.05)])

        #expect(resting.isTap(at: 0.35))
        #expect(!resting.isTap(at: 0.36))
        #expect(!finger(at: [(0, 0), (30, 0.05)]).isTap(at: 0.1))
    }

    @Test("[SR-611a0a/AK-pp93] keeps the value of a finger that rested and rolls while it lifts")
    func ignoresLift() {
        let rolled: ValueFinger = finger(at: [(8, 0), (68, 0.1), (71, 0.4), (74, 0.42)])

        #expect(rolled.way == 68)
        #expect(rolled.lastWay(at: 0.44) == 62)
        // A finger that goes on for longer means it.
        #expect(rolled.lastWay(at: 0.7) == 68)
        #expect(finger(at: [(8, 0), (68, 0.1), (88, 0.4)]).lastWay(at: 0.42) == 82)
    }

    @Test(
        "[SR-611a0a/AK-h4tx] keeps the value under a finger that only looked at it and rolls while it lifts",
        arguments: [
            [(0, 0), (3, 0.6), (7, 0.61), (8, 0.62)], [(0, 0), (4, 0.15), (8.5, 0.16)],
            [(0, 0), (6.5, 0.6), (9, 0.61)]
        ])
    func ignoresLiftAfterLook(places: [(way: Double, time: Double)]) throws {
        let looked: ValueFinger = finger(at: places)
        let end: Double = try #require(places.last?.time)

        #expect(looked.lastWay(at: end + 0.01) == 0)
        // A finger that goes on for longer means it.
        #expect(looked.lastWay(at: end + 0.3) == looked.way)
    }

    @Test("[SR-611a0a/AK-pp93] keeps the last value of a finger that never rested")
    func keepsLastPlace() {
        #expect(finger(at: [(8, 0), (28, 0.05), (48, 0.1), (53, 0.15)]).lastWay(at: 0.16) == 47)
    }

    @Test("[SR-611a0a/AK-pp93] does not follow the trembling of a finger that rests")
    func ignoresTrembling() {
        #expect(finger(at: [(8, 0), (28, 0.05), (29, 0.2), (27.5, 0.3), (28.5, 0.4)]).way == 22)
    }

    @Test("[SR-efe3d4/AK-mym0] shows the loudness until the finger leaves")
    func holdsValue() {
        let held: HeldValueModel = .init()
        #expect(held.part == nil)

        held.touch(.level(.drums))
        held.touch(.tempo)
        held.hold(.level(.drums))
        held.hold(.tempo)
        #expect(held.part == .drums)
        #expect(held.isAnother(.song) && !held.isAnother(.drums))

        held.release(.tempo)
        #expect(held.value == .level(.drums))
        held.release(.level(.drums))
        #expect(held.value == nil)
        #expect(!held.isAnother(.song))
    }

    @Test("[SR-efe3d4/AK-mym0] shows the loudness of a second finger after the first one has left")
    func followsSecondFinger() {
        let held: HeldValueModel = .init()
        held.touch(.level(.song))
        held.hold(.level(.song))
        held.touch(.level(.drums))
        held.release(.level(.song))

        held.touch(.level(.drums))
        held.hold(.level(.drums))

        #expect(held.isTouched)
        #expect(held.value == .level(.drums))
    }

    @Test("[SR-efe3d4/AK-dtwr] keeps the large number as it is while a finger only taps")
    func ignoresTap() {
        let held: HeldValueModel = .init()

        held.touch(.level(.song))
        #expect(held.isTouched)
        #expect(held.value == nil && !held.isAnother(.drums))

        held.release(.level(.song))
        #expect(!held.isTouched)
        held.hold(.level(.song))
        #expect(held.value == nil)
    }

    @Test("[SR-efe3d4/AK-mym0] tells a finger that rests from one that moves")
    func knowsRest() {
        // The control shows the value of a finger that has rested for this time.
        #expect(ValueFinger.tapTime == 0.35)
        #expect(finger(at: [(0, 0), (2, 0.05)]).isResting)
        #expect(!finger(at: [(0, 0), (8, 0.05)]).isResting)
        #expect(!finger(isUpright: true, along: [CGSize(width: 9, height: 4)]).isResting)
    }
}
