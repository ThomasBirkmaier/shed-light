import Foundation
import Observation
import PracticeCore

/// Lets the drummer see and hear whether the notes of the open song lie right on its recording, and shift them.
@Observable
final class MatchModel {
    /// The shortest time in seconds between two shifts of the sound while the finger moves the notes, because each one
    /// fades over.
    private static let shiftInterval: TimeInterval = 0.1
    private static let millisecondsPerSecond: Double = 1_000

    /// The open song.
    let practice: PracticeModel
    /// How loud the recording is, or nothing until the app has listened to it.
    private(set) var outline: SoundOutline?
    /// How far the notes lie from the place that the app had for them, in milliseconds, while a finger shifts them.
    private var shownShift: Int?

    /// The shift of the finger on the notes in milliseconds, and how much of it the sound has already.
    @ObservationIgnored private var wantedShift: Int = 0
    @ObservationIgnored private var heardShift: Int = 0
    /// The second of the recording that stays in the middle while the finger moves the notes of a silent song.
    @ObservationIgnored private var heldSecond: Double?
    /// How sure the place of the notes was before the finger shifted them, or nothing without a finger.
    @ObservationIgnored private var sourceBefore: PlacementSource?
    /// The time of the last shift of the sound.
    @ObservationIgnored private var shiftTime: TimeInterval = 0

    /// The words for the place of the notes, or nothing if there is no recording to compare them with.
    var words: PlacementWords? {
        shownShift.map(PlacementWords.init(whileMovingBy:)) ?? PlacementWords(placement)
    }

    /// Where the notes lie in the recording.
    private var placement: SongPlacement { practice.session.song.placement }

    /// Joins the page with the open song.
    init(_ practice: PracticeModel) {
        self.practice = practice
    }

    /// Lets the whole song play, from the bar before its first fill if the drummer has not started it yet: there it is
    /// easiest to recognize the notes in the recording.
    func open() {
        let isFresh: Bool = !practice.session.isPlaying && practice.session.position == .zero
        if practice.session.stage != .song {
            // The song would stay in marked bars around a section if it only left one of the two.
            practice.send(.goTo(practice.place))
        }
        let song: Song = practice.session.song
        if isFresh, let fill: Spot = song.spots.first {
            let bar: Int = max(song.practiceBarIndex(at: fill.range.lowerBound) - 1, 0)
            practice.send(.goTo(song.practiceBars[bar].range.lowerBound))
        }
    }

    /// Listens to the recording for the picture of it.
    ///
    /// - Parameter file: The recording.
    /// - Throws: The error of a file that the app cannot read.
    func listen(to file: URL) async throws {
        outline = try await .read(file)
    }

    /// Does what the drummer wants with a finger on the picture.
    func handle(_ gesture: StageGesture) {
        switch gesture {
        case .cancel:
            takeBackShift()

        case .perform(.moveStrokes(.milliseconds(let shift))):
            wantedShift = shift
            shiftSound()
            fitEmptyBars()
            endShift()

        case .preview(.moveStrokes(.milliseconds(let shift)), _):
            if heldSecond == nil, !practice.session.isPlaying {
                heldSecond = second(at: practice.place) + placement.audioOffset
            }
            sourceBefore = sourceBefore ?? placement.source
            wantedShift = shift
            showShift()

        case .tap:
            let isOver: Bool = practice.session.song.isOver(at: practice.session.position)
            practice.send(!practice.session.isPlaying && isOver ? .startOver : .togglePlayback)

        default:
            practice.handle(gesture)
        }
    }

    /// Shifts the notes by a bar, a beat or some milliseconds.
    func shift(by shift: StrokeShift) {
        practice.send(.moveStrokes(shift))
    }

    /// Takes the place as right, or goes back to the one that the app had.
    func accept(_ offer: PlacementWords.Offer) {
        practice.send(offer == .confirm ? .moveStrokes(.milliseconds(0)) : .restoreStrokes)
    }

    /// Follows the player and returns what the picture shows at a time on the clock of the display.
    func follow(at time: TimeInterval) -> MatchScene {
        _ = practice.follow(at: time)
        if practice.session.isPlaying, time - shiftTime >= Self.shiftInterval {
            shiftTime = time
            shiftSound()
        }
        let missing: Double = Double(wantedShift - heardShift) / Self.millisecondsPerSecond
        let offset: Double = placement.audioOffset + missing
        return MatchScene(
            place: heldSecond.map { second in second - offset } ?? second(at: practice.place),
            offset: offset
        )
    }

    /// Gives the sound the shift of the finger.
    private func shiftSound() {
        if wantedShift != heardShift {
            practice.send(.moveStrokes(.milliseconds(wantedShift - heardShift)))
            heardShift = wantedShift
        }
    }

    /// Gives the song the empty bars that the notes need after a long way of the finger.
    ///
    /// This waits until the finger is gone, because the sound starts anew with other bars.
    private func fitEmptyBars() {
        if wantedShift != 0, !practice.session.song.hasFittingEmptyBars {
            practice.send(.moveStrokes(.bars(0)))
        }
    }

    /// Lets the notes lie as if the finger had never moved them, because the system took it away.
    private func takeBackShift() {
        wantedShift = 0
        endShift()
    }

    /// Keeps the shift of a finger that is gone, or the doubt about the place if the finger ends where it began.
    private func endShift() {
        if wantedShift == 0, let sourceBefore: PlacementSource, sourceBefore != placement.source {
            // Each shift of the sound counts as a place that the drummer has checked, also the one back.
            practice.send(.restoreStrokes)
            heardShift = 0
        }
        shiftSound()
        if let heldSecond: Double {
            let place: Double = max(0, heldSecond - placement.audioOffset)
            practice.send(.goTo(practice.session.song.tempoMap.position(atSeconds: place)))
        }
        wantedShift = 0
        heardShift = 0
        heldSecond = nil
        shownShift = nil
        sourceBefore = nil
    }

    /// Returns the second at which the song reaches a place.
    private func second(at place: PracticeCore.Position) -> Double {
        practice.session.song.tempoMap.seconds(at: place)
    }

    /// Tells how far the notes lie from the place that the app had for them, at once and not only once they are heard.
    private func showShift() {
        let before: Double = (placement.handShift ?? 0) * Self.millisecondsPerSecond
        shownShift = Int(before.rounded()) + wantedShift - heardShift
    }
}
