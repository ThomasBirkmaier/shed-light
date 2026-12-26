import PracticeCore
import Testing

@testable import ShedLoop

/// Checks what the touches on the notes do.
@Suite("Stage")
struct StageTests {
    /// The song that the tests practice.
    private let rehearsal: Rehearsal = .init()
    /// What the screens show.
    private var model: PracticeModel { rehearsal.model }

    @Test("[SR-f00c2c/AK-jwhw] starts and stops the song with a tap")
    func togglesPlayback() {
        model.handle(StageGesture.toggle)
        #expect(model.follow(at: rehearsal.clock.time).phase != .stopped)

        model.handle(StageGesture.toggle)
        #expect(model.follow(at: rehearsal.clock.time).phase == .stopped)
    }

    @Test("[SR-f00c2c/AK-hk8p] goes from fill to fill with a swipe")
    func skipsToFills() {
        let fills: [Spot] = model.session.song.spots.filter { spot in spot.kind == .fill }

        model.send(.selectSpot(fills[0].id))
        model.handle(StageGesture.skip(1))

        #expect(model.session.stage == .fill)
        #expect(model.session.spot?.id == fills[1].id)
    }

    @Test("[SR-f00c2c/AK-v3wn] slows the song down with a movement")
    func stepsTempo() {
        let start: Int = model.session.tempo
        model.handle(StageGesture.stepTempo(-1))
        let step: Int = start - model.session.tempo
        model.handle(StageGesture.stepTempo(-1))

        #expect(start == 100)
        #expect(step > 0)
        #expect(model.session.tempo == start - step - step)
    }

    @Test("[SR-2fc49c/AK-hvdy] loops the bars that a finger marks")
    func loopsMarkedBars() {
        let bars: PositionRange = rehearsal.bars(3, to: 5)
        let end: Position = rehearsal.bars(5, to: 5).lowerBound
        model.handle(StageGesture.mark(from: bars.lowerBound, upTo: end))
        #expect(model.markedBars == bars)

        model.handle(StageGesture.loop(from: bars.lowerBound, upTo: end))

        #expect(model.markedBars == nil)
        #expect(model.session.loop == bars)
    }

    @Test("[SR-2fc49c/AK-yjhg] opens the overview when two fingers come together")
    func opensOverview() {
        model.handle(StageGesture.zoomOut)

        #expect(model.overview != nil)
    }

    @Test("shows a section that the drummer chooses while the song stands still")
    func goesToSection() {
        let section: Int = 2
        model.send(.selectSection(section))

        let start: Position = model.session.song.practiceBars[
            model.session.song.sections[section].bars.lowerBound
        ]
        .range.lowerBound
        #expect(model.follow(at: rehearsal.clock.time).position == start)
    }

    @Test("[SR-efe3d4/AK-bg4g] names a new tempo")
    func namesTempo() {
        model.handle(StageGesture.stepTempo(-1))

        #expect(model.notice?.title.contains(String(model.session.tempo)) == true)
    }

    @Test("[SR-efe3d4/AK-mym0] names the fill after a swipe")
    func namesFill() {
        let fills: [Spot] = model.session.song.spots.filter { spot in spot.kind == .fill }
        model.send(.selectSpot(fills[0].id))
        model.handle(StageGesture.skip(1))

        #expect(model.notice?.title == "Fill \(fills[1].number)")
    }
}
