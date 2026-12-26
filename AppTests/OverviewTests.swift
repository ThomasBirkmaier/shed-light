import PracticeCore
import Testing

@testable import ShedLoop

/// Checks what the drummer can do in the overview of the whole song.
@Suite("Overview")
struct OverviewTests {
    /// The song that the tests practice.
    private let rehearsal: Rehearsal = .init()
    /// What the screens show.
    private var model: PracticeModel { rehearsal.model }

    @Test("[SR-c3170a/AK-kns8] marks a section after a tap on its name")
    func marksSection() {
        model.openOverview()
        model.handle(OverviewGesture.markSection(1))

        #expect(model.overview?.selection == 4...11)
        #expect(model.overview?.range(in: model.session.song) == rehearsal.bars(5, to: 12))
    }

    @Test("[SR-c3170a/AK-jdg3] marks the bars between two others, also backwards")
    func marksBackwards() {
        model.openOverview()
        model.handle(OverviewGesture.mark(from: 3, to: 1, movesEnd: false))

        #expect(model.overview?.selection == 1...3)
    }

    @Test("[SR-c3170a/AK-wnf7] shows the bars of the loop that plays")
    func opensWithLoop() {
        model.send(.addLoop(rehearsal.bars(3, to: 6)))
        model.openOverview()

        #expect(model.overview?.selection == 2...5)
    }

    @Test("[SR-4e650b/AK-r1tb] plays the marked bars and shows their notes")
    func playsMarkedBars() {
        model.openOverview()
        rehearsal.mark(3, to: 6, movesEnd: false)
        model.playMarkedBars()

        #expect(model.session.isPlaying)
        #expect(model.session.round.ranges == [rehearsal.bars(3, to: 6)])
        #expect(model.notes.range == rehearsal.bars(3, to: 6))
        #expect(model.overview == nil)
    }

    @Test("[SR-4e650b/AK-d7nx] changes an own loop whose end moved")
    func changesOwnLoop() {
        model.send(.addLoop(rehearsal.bars(3, to: 6)))
        model.openOverview()
        rehearsal.mark(3, to: 7, movesEnd: true)
        model.playMarkedBars()

        #expect(rehearsal.ownLoops.map(\.range) == [rehearsal.bars(3, to: 7)])
        #expect(model.session.round.ranges == [rehearsal.bars(3, to: 7)])
    }

    @Test("[SR-4e650b/AK-zhxv] adds a loop for bars that are marked afresh")
    func addsLoop() {
        model.send(.addLoop(rehearsal.bars(3, to: 6)))
        model.openOverview()
        rehearsal.mark(10, to: 11, movesEnd: false)
        model.playMarkedBars()

        #expect(rehearsal.ownLoops.map(\.range) == [rehearsal.bars(3, to: 6), rehearsal.bars(10, to: 11)])
    }

    @Test("[SR-4e650b/AK-zhxv] keeps an own loop that plays with its surroundings")
    func keepsLoopInRiff() {
        model.send(.addLoop(rehearsal.bars(3, to: 6)))
        model.send(.setStage(.riff))
        model.openOverview()
        rehearsal.mark(3, to: 9, movesEnd: true)
        model.playMarkedBars()

        #expect(rehearsal.ownLoops.map(\.range).contains(rehearsal.bars(3, to: 6)))
    }

    @Test("[SR-b856cc/AK-jb14] goes on at a bar after a tap")
    func goesToBar() {
        model.send(.togglePlayback)
        model.openOverview()
        model.handle(OverviewGesture.goTo(bar: 11))

        #expect(model.session.isPlaying)
        #expect(model.follow(at: rehearsal.clock.time).position == rehearsal.bars(12, to: 12).lowerBound)
    }

    @Test("[SR-b856cc/AK-q7cd] leaves the loop after a tap on a bar outside")
    func leavesLoop() {
        model.send(.addLoop(rehearsal.bars(3, to: 6)))
        model.openOverview()
        model.handle(OverviewGesture.goTo(bar: 11))

        #expect(model.session.stage == .song)
        #expect(model.overview?.selection == nil)
        #expect(model.session.position == rehearsal.bars(12, to: 12).lowerBound)
    }

    @Test("[SR-b856cc/AK-y518] keeps the loop after a tap on a bar inside")
    func keepsLoop() {
        model.send(.addLoop(rehearsal.bars(3, to: 6)))
        model.openOverview()
        model.handle(OverviewGesture.goTo(bar: 4))

        #expect(model.session.stage == .fill)
        #expect(model.overview?.selection == 2...5)
    }

    @Test("[SR-6a493f/AK-sd5x] makes the bars larger by one step")
    func zoomsIn() {
        let overview: OverviewModel = .init(session: model.session)
        overview.setLevels([48, 16, 12, 8])
        overview.zoom(to: 16)
        overview.zoom(by: 1)

        #expect(overview.barsPerLine == 12)
    }

    @Test("[SR-6a493f/AK-vcsx] stops at the largest bars")
    func stopsAtLargestBars() {
        let overview: OverviewModel = .init(session: model.session)
        overview.setLevels([48, 16, 12, 8])
        overview.zoom(to: 8)
        overview.zoom(by: 1)

        #expect(overview.barsPerLine == 8)
        #expect(!overview.canZoomIn)
    }
}
