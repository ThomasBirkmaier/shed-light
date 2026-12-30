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
    private static func view(on stage: Stage = wideStage, style: NotationStyle = .blocks) -> StageView {
        StageView(of: song.noted, on: stage, style: style)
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

    @Test("[SR-d8d41f/AK-pw9z] shows marked bars in the middle with a quarter of a bar at each side")
    func shortLoop() {
        let time = Self.song.measures[2].start..<Self.song.measures[4].end
        let window = Self.view().window(around: time)
        let before = time.lowerBound - window.lowerBound

        #expect(before.isTogether(with: 4 + 48 * 0.01))
        #expect(before.isTogether(with: window.upperBound - time.upperBound))
    }

    @Test("[SR-d8d41f/AK-pw9z] shows all marked bars at once, however many they are")
    func wholeLoop() {
        #expect(Self.view(on: Self.uprightStage).window(around: Self.song.range) == Self.song.range)
    }

    @Test("[SR-d8d41f/AK-kx3v] shows more of the bars beside a single marked bar")
    func loopOfOneBar() {
        let time = Self.song.measures[4].range
        let window = Self.view().window(around: time)

        #expect(Self.scale(of: window).isTogether(with: 17))
        #expect(time.lowerBound - window.lowerBound > Self.barLength * 0.3)
    }

    @Test("[SR-d8d41f/AK-t7wd] starts at the start of the song for its first bar")
    func firstLoop() {
        let window = Self.view().window(around: Self.song.measures[0].range)

        #expect(window.lowerBound == 0)
        #expect(Self.scale(of: window).isTogether(with: 17))
    }

    /// The narrowest and the widest stage of the iPhones that run the app.
    @Test("[SR-d8d41f/AK-yd8r] has room for more than three bars", arguments: [575, 864])
    func barsOnSide(width: Double) {
        let stage = Stage(width: width, height: 246)

        for style in NotationStyle.allCases {
            #expect(Self.view(on: stage, style: style).length(zoom: 1) > Self.barLength * 3, "\(style)")
        }
    }

    @Test("[SR-d8d41f/AK-rf32] has room for two and a half bars upright", arguments: [355, 420])
    func barsUpright(width: Double) {
        let stage = Stage(width: width, height: 380)

        for style in NotationStyle.allCases {
            #expect(Self.view(on: stage, style: style).length(zoom: 1) >= Self.barLength * 2.5, "\(style)")
        }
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

    @Test("[SR-381791/AK-c4ts] shows a section as a whole only if it has room")
    func sectionWithRoom() {
        let view = Self.view()

        #expect(view.window(around: 48..<80, length: 40) == 44..<84)
        #expect(view.window(around: 0..<32, length: 40) == 0..<40)
        #expect(view.window(around: 48..<80, length: 30) == nil)
    }

    @Test("[SR-79280c/AK-nf62] moves a part up to the ends of the song, also from beyond them")
    func movedPart() {
        let view = Self.view()

        #expect(view.moved(20..<60, by: 10) == 30..<70)
        #expect(view.moved(20..<60, by: -30) == 0..<40)
        #expect(view.moved(20..<60, by: 200) == 104..<144)
        #expect(view.moved(-12..<28, by: 2) == -10..<30)
        #expect(view.moved(-12..<28, by: -5) == -12..<28)
        #expect(view.moved(116..<156, by: 5) == 116..<156)
    }

    @Test("[SR-d42de5/AK-xz25] shows a bar at least and the whole song at most")
    func limits() {
        let view = Self.view()

        #expect(view.kept(20..<22) == 20..<36)
        #expect(view.kept(-100..<500) == Self.song.range)
        #expect(view.kept(-8..<40) == 0..<48)
    }

    @Test("[SR-d42de5/AK-tnhs] leaves a part beyond the ends of the song where it is")
    func partBeyondEnds() {
        let view = Self.view()

        #expect(view.kept(-8..<32, after: -12..<28) == -8..<32)
        #expect(view.kept(-16..<44, after: -12..<28) == -12..<48)
        #expect(view.kept(110..<150, after: 116..<156) == 110..<150)
        #expect(view.kept(130..<170, after: 116..<156) == 116..<156)
        #expect(view.kept(-8..<32, after: 4..<44) == 0..<40)
        #expect(view.kept(-12..<200, after: -12..<28) == Self.song.range)
    }
}
