import Testing

@testable import ShedLight

/// Checks how much of the song its line shows.
@Suite("Layout of the line of the song")
struct SongLineLayoutTests {
    /// The place of the stick in the whole song.
    private static let stick: Double = 150

    /// The line of a song that has no room on it.
    private let long: SongLineLayout = .init(width: 440, end: 900)

    @Test(
        "[SR-c9317b/AK-yffv] gives a quarter note the same width in every long song",
        arguments: [800.0, 2_000, 6_000])
    func showsStretch(end: Double) {
        let layout: SongLineLayout = .init(width: 440, end: end)

        #expect(!layout.showsAll)
        #expect(layout.scale * 4 == 2.8)
    }

    @Test("[SR-c9317b/AK-n8pf] fills the line with a song that nearly has room", arguments: [64.0, 760])
    func fillsLine(end: Double) {
        let layout: SongLineLayout = .init(width: 440, end: end)

        #expect(layout.showsAll)
        #expect(abs(layout.scale * end - 400) < 0.01)
        for place: Double in [0, end] {
            let start: Double = layout.start(around: nil, place: place, stick: Self.stick)
            #expect(abs(start * layout.scale + 20) < 0.01)
        }
    }

    @Test("[SR-c9317b/AK-w5jt] starts a short loop at the place of the stick, and centers a longer one")
    func placesLoop() {
        for place: Double in [100, 300] {
            let short: Double = long.start(around: 100..<400, place: place, stick: Self.stick)
            #expect(abs((100 - short) * long.scale - Self.stick) < 0.01)
            let middle: Double = long.start(around: 100..<600, place: place, stick: Self.stick)
            #expect(abs(middle + long.length / 2 - 350) < 0.01)
        }
    }

    @Test("[SR-c9317b/AK-w5jt] flows through a loop that is longer than the line")
    func followsLoop() {
        for place: Double in [100, 500] {
            let start: Double = long.start(around: 100..<700, place: place, stick: Self.stick)
            #expect(abs((place - start) * long.scale - Self.stick) < 0.01)
        }
    }
}
