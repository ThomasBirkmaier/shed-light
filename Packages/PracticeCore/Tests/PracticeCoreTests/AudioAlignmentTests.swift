import Testing

@testable import PracticeCore

/// Checks how the app finds the shift between a recording and the MIDI file.
@Suite
struct AudioAlignmentTests {
    private static let song: Song = Sketch.threeSections.song

    @Test("[SR-ee5006/AK-ht7y] finds the shift of a recording", arguments: [-0.21, -0.05, 0, 0.108, 0.4])
    func shifted(shift: Double) {
        var recording = TestRecording(seconds: Self.song.duration + 1)
        recording.play(Self.song, shiftedBy: shift)
        let alignment = recording.alignment(with: Self.song)

        #expect(alignment.isReliable)
        #expect(abs(alignment.offset - shift) <= 0.005)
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

    @Test("[SR-ee5006/AK-z469] claims no shift for a recording without the drums of the song")
    func otherRecording() {
        let noise = TestRecording(seconds: Self.song.duration)
        var other = TestRecording(seconds: Self.song.duration)
        for step in 0..<150 {
            other.strike(atSecond: Double(step * step % 487) / 10.3, loudness: 0.5)
        }
        let silence = AudioOnsets(sampleRate: TestRecording.sampleRate)

        #expect(noise.alignment(with: Self.song) == .unknown)
        #expect(other.alignment(with: Self.song) == .unknown)
        #expect(AudioAlignment.measure(Self.song, against: silence) == .unknown)
        #expect(AudioAlignment.unknown.offset == 0)
        #expect(!AudioAlignment.unknown.isReliable)
    }
}
