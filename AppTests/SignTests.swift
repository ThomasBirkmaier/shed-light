import Foundation
import Notation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks the sign behind the notes, which tells that a tap on them starts the song.
@Suite("Sign behind the notes")
struct SignTests {
    /// A song that is ready for practicing.
    private let rehearsal: Rehearsal = .init()

    /// The sign that the notes show now.
    private var sign: StageSign { rehearsal.model.follow(at: rehearsal.clock.time).sign }

    /// Lets the song go on for some seconds and returns each sign once, in the order in which they appeared.
    private func signs(during duration: TimeInterval) -> [StageSign] {
        let end: TimeInterval = rehearsal.clock.time + duration
        var seen: [StageSign] = [sign]
        while rehearsal.clock.time < end {
            rehearsal.clock.time += 0.01
            if sign != seen.last {
                seen.append(sign)
            }
        }
        return seen
    }

    @Test("[SR-f54f95/AK-h4qz] stands there while the song stands still")
    func tellsHowToStart() {
        #expect(sign == .start)

        rehearsal.model.tap(at: 0)
        #expect(signs(during: 1) == [.nothing])

        rehearsal.model.tap(at: 1)
        #expect(sign == .start)
    }

    @Test("[SR-f54f95/AK-h4qz] goes within 0.16 seconds and comes back within 0.26 seconds")
    func fades() {
        var fade: SignFade = .init()

        fade.follow(isShown: false, after: 0.08, hasMotion: true)
        #expect(abs(fade.share - 0.5) < 0.001)
        #expect(fade.size > 1)
        fade.follow(isShown: false, after: 0.081, hasMotion: true)
        #expect(fade.share == 0)

        fade.follow(isShown: true, after: 0.13, hasMotion: true)
        #expect(abs(fade.share - 0.5) < 0.001)
        fade.follow(isShown: true, after: 0.131, hasMotion: true)
        #expect(fade.share == 1)
        #expect(fade.size == 1)
    }

    @Test("[SR-f54f95/AK-h4qz] appears at once if the drummer wants no motion")
    func jumps() {
        var fade: SignFade = .init()

        fade.follow(isShown: false, after: 0.01, hasMotion: false)
        #expect(fade.share == 0)
        fade.follow(isShown: true, after: 0.01, hasMotion: false)
        #expect(fade.share == 1)
    }

    @Test("[SR-f54f95/AK-v7mk] gives way to the beats of the count-in")
    func countsIn() {
        rehearsal.model.set(\.countInBars, to: 1)

        rehearsal.model.tap(at: 0)

        let beats: [StageSign] = (1...4).map(StageSign.count)
        #expect(signs(during: 10).filter { sign in sign != .nothing } == beats)
        #expect(sign == .nothing)
    }

    @Test("[SR-f54f95/AK-b2xw] stays away while a finger moves a song that plays")
    func staysAway() {
        rehearsal.model.tap(at: 0)
        #expect(signs(during: 1) == [.nothing])

        rehearsal.model.handle(.scrub(rehearsal.bars(3, to: 3).lowerBound))
        #expect(sign == .nothing)

        rehearsal.model.handle(.endScrub)
        #expect(sign == .nothing)
    }

    @Test(
        "[SR-f54f95/AK-c5tj] stands in the middle of the rows of the drums and stays inside them",
        arguments: [Stage(width: 420, height: 440), Stage(width: 720, height: 220)]
    )
    func standsInTheMiddle(on stage: Stage) {
        let names: Double = 52
        let top: Double = 10
        let height: Double = stage.height - 2 * top

        let place: SignPlace = .init(from: names, top: top, height: height, on: stage)

        let rows: ClosedRange<Double> = top + StageFrame.headHeight...top + height
        #expect(abs(place.center.x - (names + stage.width) / 2) < 0.001)
        #expect(abs(place.center.y - (rows.lowerBound + rows.upperBound) / 2) < 0.001)
        #expect(place.center.y - place.size >= rows.lowerBound)
        #expect(place.center.y + place.size <= rows.upperBound)
    }
}
