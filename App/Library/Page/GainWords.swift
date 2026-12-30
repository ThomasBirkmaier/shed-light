import Foundation
import PracticeCore

/// The words for how loud a song plays, and for who decided it.
struct GainWords: Equatable {
    /// The largest number of digits behind the point of a gain.
    private static let digits: Int = 1

    /// The gain with its unit.
    let value: String
    /// The sentence that tells where the gain comes from.
    let text: String
    /// Tells whether the drummer chose the gain and can give it up again.
    let isChosen: Bool

    /// Describes how loud the song of a session plays.
    init(_ session: PracticeSession) {
        value = "\(Self.number(session.gainDecibels)) dB"
        isChosen = session.record.chosenGain != nil
        if isChosen {
            text = "Set by hand."
        } else if session.settings.matchesLoudness {
            // Not that it is as loud as they are: high peaks can keep a song quieter.
            text = "Set to match the other songs."
        } else {
            text = "As recorded."
        }
    }

    /// Returns a gain in decibels as a number with its sign.
    private static func number(_ decibels: Double) -> String {
        decibels.formatted(
            .number
                .precision(.fractionLength(0...digits))
                .sign(strategy: .always(includingZero: false))
        )
    }
}
