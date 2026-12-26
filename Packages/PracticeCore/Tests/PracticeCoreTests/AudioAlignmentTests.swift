import Testing

@testable import PracticeCore

/// Checks how the app finds the shift between a recording and the MIDI file.
@Suite
struct AudioAlignmentTests {
    private static let song: Song = Sketch.threeSections.song

    /// A song with the same beat in each of its bars.
    private static let oneBeat = Sketch(bars: .init(repeating: Sketch.groove, count: 24))

    /// A song whose strokes all lie on quarter notes.
    private static let quarters = Sketch(
        bars: .init(
            repeating: [
                .hiHatClosed: "x---x---x---x---", .snare: "----X-------X---", .kick: "X-------X-------"
            ],
            count: 24
        )
    )

    /// Returns the result for a recording of a song at a tempo that starts late, or early with a minus.
    private static func alignment(of sketch: Sketch, tempo: Int, shift: Double) -> AudioAlignment {
        var sketch = sketch
        sketch.tempos = [0: tempo]
        var recording = TestRecording(seconds: sketch.song.duration + 1 + shift)
        recording.play(sketch.song, shiftedBy: shift)
        return recording.alignment(with: sketch.song)
    }

    @Test(
        "[SR-ee5006/AK-ht7y] finds the shift of a recording",
        arguments: [-16, -4.608, -0.5, -0.21, -0.05, 0, 0.108, 0.4, 0.5, 4.608, 30])
    func shifted(shift: Double) {
        let alignment = Self.alignment(of: .threeSections, tempo: 120, shift: shift)

        #expect(alignment.isReliable)
        #expect(abs(alignment.offset - shift) <= 0.005)
    }

    @Test("[SR-ee5006/AK-h4k2] finds the place of a part of the song", arguments: [4, 9, 14])
    func part(firstBar: Int) {
        let whole = Sketch.threeSections
        var recording = TestRecording(seconds: whole.song.duration + 1)
        recording.play(whole.song, shiftedBy: 0.108)
        let part = Sketch(bars: Array(whole.bars[firstBar...]))
        let place = whole.song.tempoMap.seconds(at: whole.start(ofBar: firstBar)) + 0.108

        let alignment = recording.alignment(with: part.song)

        #expect(alignment.isReliable)
        #expect(abs(alignment.offset - place) <= 0.005)
    }

    @Test("[SR-ee5006/AK-k2fc] finds the same shift if the recording comes in pieces")
    func pieces() {
        var recording = TestRecording(seconds: Self.song.duration + 1)
        recording.play(Self.song, shiftedBy: 0.108)
        var onsets = AudioOnsets(sampleRate: TestRecording.sampleRate)
        for start in stride(from: 0, to: recording.samples.count, by: 1_001) {
            onsets.append(Array(recording.samples[start...].prefix(1_001)).span)
        }

        #expect(AudioAlignment.measure(Self.song, against: onsets) == recording.alignment(with: Self.song))
    }

    @Test(
        "[SR-ee5006/AK-pcrs] is never sure of a shift that is a beat away from the true one",
        arguments: [60, 81, 90, 120, 180, 240],
        [-0.6, -0.4, 0.4, 0.6]
    )
    func beatAway(tempo: Int, shift: Double) {
        let phrases = Sketch(bars: Sketch.phrase + Sketch.phrase + Sketch.phrase + Sketch.phrase)
        for sketch in [.threeSections, Self.oneBeat, phrases] {
            let alignment = Self.alignment(of: sketch, tempo: tempo, shift: shift)

            #expect(!alignment.isReliable || abs(alignment.offset - shift) <= 0.005)
        }
    }

    @Test(
        "[SR-ee5006/AK-hc7v] names the most likely shift of a song with one beat",
        arguments: [90, 120, 200])
    func likelyShift(tempo: Int) {
        let alignment = Self.alignment(of: Self.oneBeat, tempo: tempo, shift: 0.108)

        #expect(alignment.isFound)
        #expect(!alignment.isReliable)
        #expect(abs(alignment.offset - 0.108) <= 0.005)
    }

    @Test(
        "[SR-ee5006/AK-d5tw] is sure of no shift for a recording with the tempo of the song but without drums",
        arguments: [90, 120, 140, 240])
    func drumless(tempo: Int) {
        for sketch in [Sketch.threeSections, Self.quarters] {
            var sketch = sketch
            sketch.tempos = [0: tempo]
            var recording = TestRecording(seconds: sketch.song.duration)
            for eighth in stride(from: 1, to: 8 * sketch.bars.count, by: 2) {
                recording.strike(atSecond: Double(eighth) * 30 / Double(tempo), loudness: 0.4)
            }

            #expect(!recording.alignment(with: sketch.song).isReliable)
        }
    }

    @Test("[SR-ee5006/AK-z469] claims no shift for a recording without the drums of the song")
    func otherRecording() {
        let noise = TestRecording(seconds: Self.song.duration)
        let shortNoise = TestRecording(seconds: 0.2)
        var other = TestRecording(seconds: Self.song.duration)
        for step in 0..<150 {
            other.strike(atSecond: Double(step * step % 487) / 10.3, loudness: 0.5)
        }
        let silence = AudioOnsets(sampleRate: TestRecording.sampleRate)

        #expect(noise.alignment(with: Self.song) == .unknown)
        #expect(shortNoise.alignment(with: Self.song) == .unknown)
        #expect(other.alignment(with: Self.song) == .unknown)
        #expect(AudioAlignment.measure(Self.song, against: silence) == .unknown)
        #expect(AudioAlignment.unknown.offset == 0)
        #expect(!AudioAlignment.unknown.isFound)
        #expect(!AudioAlignment.unknown.isReliable)
    }
}
