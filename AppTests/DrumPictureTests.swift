import Notation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks which drum of the pictures stands for an instrument of a song.
@Suite("Drums of the pictures")
struct DrumPictureTests {
    @Test("[SR-f71d30/AK-k4rx] tells the foot on the hi-hat from a stick on it")
    func pedal() {
        #expect(DrumInstrument.hiHatPedal.drum == .hiHatPedal)
        #expect(DrumInstrument.hiHatClosed.drum == .hiHat)
    }
}
