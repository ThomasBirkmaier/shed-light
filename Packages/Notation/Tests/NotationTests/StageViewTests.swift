import Testing

@testable import Notation

/// Checks which part of a song a stage shows.
@Suite
struct StageViewTests {
    /// A stage of an iPhone on its side.
    private static let wideStage = Stage(width: 654, height: 246)
    /// A stage of an upright iPhone.
    private static let uprightStage = Stage(width: 420, height: 380)
    /// The length of a bar in sixteenth notes.
    private static let barLength: Double = 16
    /// A bar with a fill.
    private static let fillBar = Tab.fill([.highTom: "--------XXXX----", .snare: "XXXX----XXXX----"])
    /// A bar without a fill.
    private static let calmBar = Tab.groove([.snare: "----X-------X---", .kick: "X-------X-------"])
    /// A song with a fill in its fourth and one in its last bars.
    private static let song = TabSong([
        calmBar, calmBar, calmBar, fillBar, calmBar, calmBar, calmBar, fillBar, fillBar
    ])
    /// The view of a song.
    private static func view(on stage: Stage = wideStage) -> StageView {
        StageView(of: song.noted, on: stage, style: .blocks)
    }

    /// The width of a sixteenth note while the stage shows a part of the song.
    private static func scale(of window: Range<Double>, on stage: Stage = wideStage) -> Double {
        view(on: stage).room / (window.upperBound - window.lowerBound)
    }

    @Test("[SR-d8d41f/AK-yd8r] shows more than three bars at once on a wide stage")
    func wideStage() {
        let view = Self.view(on: Self.wideStage)

        #expect(view.length(zoom: 1).isTogether(with: view.room / 10.5))
        #expect((3.0...4).contains(view.length(zoom: 1) / Self.barLength))
    }

    @Test("[SR-d8d41f/AK-rf32] shows more than three bars at once on an upright stage")
    func uprightStage() {
        let view = Self.view(on: Self.uprightStage)

        #expect(view.length(zoom: 1).isTogether(with: view.room / 7))
        #expect((3.0...4).contains(view.length(zoom: 1) / Self.barLength))
    }

    @Test("[SR-d8d41f/AK-yd8r] shows more bars of the song if the drummer wants smaller notes")
    func zoomedSong() {
        let view = Self.view(on: Self.wideStage)

        #expect(view.length(zoom: 0.5).isTogether(with: view.length(zoom: 1) * 2))
        #expect(view.length(zoom: 0.01) == Self.song.range.upperBound)
        #expect(view.zoom(ofLength: view.room / 21).isTogether(with: 2))
    }

    @Test("[SR-d8d41f/AK-pw9z] shows a loop in the middle with a quarter of a bar at each side")
    func shortLoop() {
        let time = Self.song.measures[2].start..<Self.song.measures[4].end
        let window = Self.view().window(around: time)
        let before = time.lowerBound - window.lowerBound

        #expect(before.isTogether(with: 4 + 48 * 0.01))
        #expect(before.isTogether(with: window.upperBound - time.upperBound))
    }

    @Test("[SR-d8d41f/AK-pw9z] shows all bars of a loop at once, however many it has")
    func wholeLoop() {
        #expect(Self.view(on: Self.uprightStage).window(around: Self.song.range) == Self.song.range)
    }

    @Test("[SR-d8d41f/AK-kx3v] shows more of the bars beside a loop of one bar")
    func loopOfOneBar() {
        let time = Self.song.measures[4].range
        let window = Self.view().window(around: time)

        #expect(Self.scale(of: window).isTogether(with: 17))
        #expect(time.lowerBound - window.lowerBound > Self.barLength * 0.3)
    }

    @Test("[SR-d8d41f/AK-t7wd] starts at the start of the song for a loop of its first bars")
    func firstLoop() {
        let window = Self.view().window(around: Self.song.measures[0].range)

        #expect(window.lowerBound == 0)
        #expect(Self.scale(of: window).isTogether(with: 17))
    }

    @Test("[SR-381791/AK-nhkh] shows a time at the same place, also at both ends", arguments: [0.0, 60, 144])
    func flowingSong(position: Double) {
        let part = Self.view().flow(at: position, length: 40)

        #expect((part.upperBound - part.lowerBound).isTogether(with: 40))
        #expect((position - part.lowerBound).isTogether(with: 12))
    }

    @Test("[SR-381791/AK-gw05] stands still if the whole song is in view")
    func standingSong() {
        #expect(Self.view().flow(at: 100, length: 144) == Self.song.range)
    }

    @Test("[SR-381791/AK-c4ts] has room for a section while its notes stay large", arguments: [true, false])
    func roomForSection(isWide: Bool) {
        let longSong = TabSong(Array(repeating: Self.calmBar, count: 20))
        let stage = isWide ? Self.wideStage : Self.uprightStage
        let view = StageView(of: longSong.noted, on: stage, style: .blocks)
        let longest = isWide ? 11 : 8

        #expect(view.hasRoom(for: 32..<Double(2 + longest) * Self.barLength))
        #expect(!view.hasRoom(for: 32..<Double(3 + longest) * Self.barLength))
    }

    @Test("[SR-d8d41f/AK-mdk1] shows a bar at least and the whole song at most")
    func limits() {
        let view = Self.view()

        #expect(view.kept(20..<22) == 20..<36)
        #expect(view.kept(-100..<500) == Self.song.range)
        #expect(view.kept(-8..<40) == 0..<48)
    }
}
