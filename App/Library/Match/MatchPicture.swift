import PracticeCore
import SwiftUI

/// The recording and the notes of the open song, which the drummer moves with a finger.
struct MatchPicture: UIViewRepresentable {
    /// Knows how the notes lie against the recording.
    let model: MatchModel
    /// The name of the part of the song that the recording holds.
    let soundName: String

    func makeUIView(context _: Context) -> MatchView {
        let view: MatchView = .init()
        view.follow = { [model] time in model.follow(at: time) }
        view.handle = { [model] gesture in model.handle(gesture) }
        view.isAccessibilityElement = true
        view.accessibilityIdentifier = "match"
        view.accessibilityLabel = "Recording and notes"
        view.accessibilityHint = "Starts and stops the song"
        view.accessibilityTraits = [.allowsDirectInteraction, .startsMediaSession]
        return view
    }

    func updateUIView(_ view: MatchView, context _: Context) {
        view.content = MatchContent(
            song: model.practice.session.song,
            picture: model.practice.picture,
            version: model.practice.pictureVersion,
            outline: model.outline,
            soundName: soundName
        )
    }
}
