import Foundation
import PracticeCore

/// The words for how sure the place of the notes in the recording is, and what the drummer can do about it.
struct PlacementWords: Equatable {
    /// The one thing that the drummer can do about the place.
    enum Offer: String {
        /// To take it as right.
        case confirm = "Looks right"
        /// To go back to the place that the app had.
        case undo = "Undo"
    }

    private static let millisecondsPerSecond: Double = 1_000
    /// The number of digits behind the point of a shift in seconds.
    private static let secondDigits: Int = 2

    /// The state in a few words, which stand out, or nothing if all is well.
    let warning: String?
    /// The sentence behind them.
    let text: String
    /// What the drummer can do, or nothing if there is nothing to do.
    let offer: Offer?

    /// Describes a place, or returns nothing if the song has no recording to compare it with.
    init?(_ placement: SongPlacement) {
        switch placement.source {
        case .byHand:
            let shift: Int = .init(((placement.handShift ?? 0) * Self.millisecondsPerSecond).rounded())
            warning = nil
            text = shift == 0 ? "Checked by you." : "Set by hand: \(Self.words(for: shift))."
            offer = shift == 0 ? nil : .undo

        case .measured:
            warning = nil
            text = "The app lined up the notes by itself."
            offer = nil

        case .notFound:
            warning = "No match found."
            text = "Move the notes into place."
            offer = .confirm

        case .unmeasured:
            return nil

        case .unsure:
            warning = "Not sure."
            text = "Does the click match the recording?"
            offer = .confirm
        }
    }

    /// Describes a place that a finger is changing, by its shift in milliseconds from the one that the app had.
    init(whileMovingBy shift: Int) {
        warning = "\(Self.words(for: shift))."
        text = "Set by hand."
        offer = nil
    }

    /// Returns a shift in milliseconds in words; long ones are easier to read in seconds.
    private static func words(for shift: Int) -> String {
        let length: Double = abs(Double(shift))
        let seconds: String = (length / millisecondsPerSecond)
            .formatted(.number.precision(.fractionLength(secondDigits)))
        let amount: String = length < millisecondsPerSecond ? "\(abs(shift)) ms" : "\(seconds) s"
        return "\(amount) \(shift < 0 ? "earlier" : "later")"
    }
}
