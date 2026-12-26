import Testing

@testable import ShedLoop

/// Checks how much of the song its line shows.
@Suite("Layout of the line of the song")
struct SongLineLayoutTests {
    @Test(
        "[SR-c9317b/AK-yffv] shows a section with bars that are neither too wide nor too narrow",
        arguments: [2, 8, 60])
    func showsSection(length: Int) {
        let layout: SongLineLayout = .init(width: 420, sectionLengths: Array(repeating: length, count: 9))

        let barWidth: Double = layout.barWidth(around: nil, zoom: 1)

        #expect((12...24).contains(barWidth))
        #expect(length > 8 || barWidth * Double(length) < 420)
    }

    @Test("[SR-c9317b/AK-n8pf] shows all bars of a long loop")
    func showsLongLoop() {
        let layout: SongLineLayout = .init(width: 420, sectionLengths: Array(repeating: 8, count: 12))
        let loop: Range<Double> = 20..<60

        let barWidth: Double = layout.barWidth(around: loop, zoom: 1)
        let center: Double = layout.center(around: loop, place: 30, barWidth: barWidth)

        #expect(210 + (loop.lowerBound - center) * barWidth > 0)
        #expect(210 + (loop.upperBound - center) * barWidth < 420)
    }

    @Test("[SR-c9317b/AK-ksh6] puts a short song into the middle")
    func centersShortSong() {
        let layout: SongLineLayout = .init(width: 420, sectionLengths: [4])

        for place: Double in [0, 2, 4] {
            #expect(
                layout.center(around: nil, place: place, barWidth: layout.barWidth(around: nil, zoom: 1)) == 2
            )
        }
    }
}
