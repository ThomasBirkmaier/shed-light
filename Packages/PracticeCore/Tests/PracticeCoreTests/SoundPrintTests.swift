import Testing

@testable import PracticeCore

/// Checks how the app finds out whether one recording is in another one.
@Suite
struct SoundPrintTests {
    private static let sampleRate: Double = 8_000
    private static let seconds: Int = 40

    /// Returns even noise like that of a loud band.
    private static func band(seed: UInt64) -> [Float] {
        var noise = Noise(state: seed)
        return (0..<seconds * Int(sampleRate)).map { _ in noise.next() * 0.4 }
    }

    /// Returns strokes twice a second that fade away, each as noise of its own.
    private static func drums(seed: UInt64) -> [Float] {
        var noise = Noise(state: seed)
        return (0..<seconds * Int(sampleRate)).map { index in
            let place = Float(index % 4_000) / 4_000
            return noise.next() * max(1 - place * 4, 0)
        }
    }

    /// Mixes recordings as music programs do for a loud song, which cuts off the peaks.
    private static func mix(_ first: [Float], _ second: [Float]) -> [Float] {
        zip(first, second).map { one, other in min(max((one + other) * 0.8, -0.6), 0.6) }
    }

    private static func soundPrint(of samples: [Float]) -> SoundPrint {
        var print = SoundPrint(sampleRate: sampleRate)
        print.append(samples.span)
        return print
    }

    @Test("[SR-175d1b/AK-r3sm] finds the drums in a recording of everything")
    func findsDrums() {
        let drums = Self.drums(seed: 1)
        let mix = Self.soundPrint(of: Self.mix(Self.band(seed: 2), drums))

        #expect(mix.comparison(with: Self.soundPrint(of: drums)) == .holdsOther)
        #expect(Self.soundPrint(of: drums).comparison(with: mix) == .isInOther)
        #expect(SoundComparison.isInOther.reversed == .holdsOther)
    }

    @Test("[SR-175d1b/AK-r3sm] finds the drums in a song in which the others are quiet")
    func findsLoudDrums() {
        let drums = Self.drums(seed: 1)
        let mix = Self.soundPrint(
            of: zip(Self.band(seed: 2), drums).map { band, stroke in band * 0.05 + stroke }
        )

        #expect(mix.comparison(with: Self.soundPrint(of: drums)) == .holdsOther)
    }

    @Test("[SR-175d1b/AK-r3sm] finds drums that hardly pause in a song in which the others play low notes")
    func findsDrumsOverBass() {
        let pause = 30_000..<30_400
        let drums = Self.band(seed: 1).enumerated().map { index, sample in
            pause.contains(index % 32_000) ? 0 : sample
        }
        let bass = drums.indices.map { index in abs(Float(index % 160) / 80 - 1) - 0.5 }
        let mix = Self.soundPrint(of: zip(bass, drums).map(+))

        #expect(mix.comparison(with: Self.soundPrint(of: drums)) == .holdsOther)
    }

    @Test("[SR-175d1b/AK-k9ty] finds no drums in a recording without them")
    func findsNoDrums() {
        let drums = Self.soundPrint(of: Self.drums(seed: 1))

        #expect(Self.soundPrint(of: Self.band(seed: 2)).comparison(with: drums) == .different)
        #expect(drums.comparison(with: Self.soundPrint(of: Self.drums(seed: 3))) == .different)
    }

    @Test("[SR-175d1b/AK-r3sm] finds the drums if one of the recordings starts with more silence")
    func findsShiftedDrums() {
        let drums = Self.drums(seed: 1)
        let mix = Self.mix(Self.band(seed: 2), drums)
        for shift in [1, 5, 201, 390] {
            let silence = [Float](repeating: 0, count: shift)

            #expect(
                Self.soundPrint(of: silence + mix).comparison(with: Self.soundPrint(of: drums)) == .holdsOther
            )
            #expect(
                Self.soundPrint(of: silence + drums).comparison(with: Self.soundPrint(of: mix)) == .isInOther
            )
        }
    }

    @Test("[SR-175d1b/AK-p4jb] leaves it open which recording is in the other if each has its own sound")
    func leavesOpen() {
        let drums = Self.drums(seed: 1)
        let song = Self.soundPrint(of: Self.mix(Self.band(seed: 2), drums))
        let other = Self.soundPrint(of: Self.mix(Self.band(seed: 3), drums))

        #expect(song.comparison(with: other) == .overlapping)
        #expect(song.comparison(with: song) == .overlapping)
    }

    @Test("[SR-175d1b/AK-p4jb] takes a song with a click for the same song")
    func findsSameSong() {
        let song = Self.mix(Self.band(seed: 2), Self.drums(seed: 1)).enumerated().map { index, sample in
            index < Int(Self.sampleRate) * 8 ? 0 : sample
        }
        let click = Self.drums(seed: 4).map { sample in sample * 0.1 }
        let withClick = Self.soundPrint(of: Self.mix(song, click))

        #expect(withClick.comparison(with: Self.soundPrint(of: song)) == .overlapping)
    }

    @Test("[SR-175d1b/AK-p4jb] compares recordings that come in pieces, are short or hold no sound")
    func comparesAnything() {
        let drums = Self.drums(seed: 1)
        var pieces = SoundPrint(sampleRate: Self.sampleRate)
        for start in stride(from: 0, to: drums.count, by: 999) {
            pieces.append(Array(drums[start..<min(start + 999, drums.count)]).span)
        }
        let mix = Self.soundPrint(of: Self.mix(Self.band(seed: 2), drums))
        let silence = Self.soundPrint(of: [.nan] + .init(repeating: 0, count: drums.count))

        #expect(mix.comparison(with: pieces) == .holdsOther)
        #expect(mix.comparison(with: silence) == .different)
        #expect(mix.comparison(with: SoundPrint(sampleRate: 0)) == .different)
        #expect(silence.comparison(with: silence) == .different)
    }
}
