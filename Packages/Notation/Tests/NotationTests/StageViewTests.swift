import Testing

@testable import Notation

/// Checks which part of a song a stage shows and when it moves on.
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
    /// A song with a fill that starts in the last bar of the first page and lasts two bars.
    private static let songWithLongFill = TabSong([calmBar, calmBar, fillBar, fillBar, calmBar, calmBar])

    /// The view of a song.
    private static func view(on stage: Stage = wideStage, of song: TabSong = song) -> StageView {
        StageView(of: song.noted, on: stage, style: .blocks)
    }

    /// The first bars of all parts that the stage shows while a song plays, counted from 0.
    private static func pages(on stage: Stage, of song: TabSong = song, length: Double? = nil) -> [Int] {
        let view = view(on: stage, of: song)
        let shown = length ?? view.length(zoom: 1)
        var starts: [Int] = []
        var time: Double? = 0
        while let position = time {
            starts.append(Int(position / barLength))
            time = view.turn(from: view.page(at: position, length: shown), until: song.range.upperBound)
        }
        return starts
    }

    /// The width of a sixteenth note while the stage shows a part of the song.
    private static func scale(of window: Range<Double>, on stage: Stage = wideStage) -> Double {
        view(on: stage).room / (window.upperBound - window.lowerBound)
    }

    @Test("[SR-d8d41f/AK-yd8r] shows three bars at once on a wide stage")
    func wideStage() {
        #expect(Self.view(on: Self.wideStage).length(zoom: 1) == Self.barLength * 3)
    }

    @Test("[SR-d8d41f/AK-rf32] shows three bars at once on an upright stage")
    func uprightStage() {
        #expect(Self.view(on: Self.uprightStage).length(zoom: 1) == Self.barLength * 3)
    }

    @Test("[SR-d8d41f/AK-yd8r] shows more bars of the song if the drummer wants smaller notes")
    func zoomedSong() {
        let view = Self.view(on: Self.wideStage)

        #expect(view.length(zoom: 0.5) == Self.barLength * 7)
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

    @Test("[SR-ab76a8/AK-ryy4] moves on at the start of a fill that would not have room")
    func cutFill() {
        #expect(Self.pages(on: Self.wideStage, of: Self.songWithLongFill).prefix(2) == [0, 2])
    }

    @Test("[SR-ab76a8/AK-rndc] has room for a fill and the bar before it")
    func roomForFill() {
        let long = TabSong([Self.calmBar, Self.fillBar, Self.fillBar, Self.fillBar, Self.calmBar])

        #expect(Self.view(of: long).length(zoom: 1) == Self.barLength * 4)
        #expect(Self.view(of: long).length(zoom: 1.5) == Self.barLength * 2)
    }

    @Test("[SR-3652e2/AK-nhkh] stands still until the last bar that it shows as a whole")
    func stillPage() {
        #expect(Self.view().turn(from: 0..<48, until: 144) == Self.song.measures[2].start)
        #expect(Self.view().turn(from: 71..<119, until: 144) == Self.song.measures[6].start)
    }

    @Test("[SR-3652e2/AK-nhkh] stands still until the end of what it shows if that is less than two bars")
    func onlyBar() {
        let view = Self.view()

        #expect(view.turn(from: 0..<16, until: 144) == 16)
        #expect(view.turn(from: 4..<24, until: 144) == 24)
        #expect(view.page(at: 24, length: 16) == 16..<32)
        #expect(Self.pages(on: Self.wideStage, length: Self.barLength).prefix(4) == [0, 1, 2, 3])
    }

    @Test("[SR-3652e2/AK-yhyn] stands still until the end of a fill if a beat after it is in view")
    func stillFill() {
        #expect(Self.view().turn(from: 20..<68, until: 144) == Self.song.measures[4].start)
        #expect(Self.view().turn(from: 20..<67, until: 144) == Self.song.measures[3].start)
    }

    @Test("[SR-3652e2/AK-yhyn] shows a fill at the edge with the bars around it if there is room for them")
    func roomForLanding() {
        #expect(Self.view().turn(from: 0..<64, until: 144) == Self.song.measures[2].start)
        #expect(Self.view().turn(from: 32..<64, until: 144) == Self.song.measures[3].start)
    }

    @Test("[SR-3652e2/AK-yhyn] moves on within a fill that is longer than the stage")
    func tooLongFill() {
        #expect(Self.view(of: Self.songWithLongFill).turn(from: 32..<48, until: 96) == 48)
    }

    @Test("[SR-3652e2/AK-gw05] never moves beyond the end of the song or of a loop")
    func lastPage() {
        let view = Self.view()

        #expect(view.turn(from: 96..<144, until: 144) == nil)
        #expect(view.page(at: 130, length: 48) == 96..<144)
        #expect(view.turn(from: 32..<80, until: 72) == nil)
    }

    @Test("[SR-d8d41f/AK-mdk1] shows a bar at least and the whole song at most")
    func limits() {
        let view = Self.view()

        #expect(view.kept(20..<22) == 20..<36)
        #expect(view.kept(-100..<500) == Self.song.range)
        #expect(view.kept(-8..<40) == 0..<48)
    }
}
