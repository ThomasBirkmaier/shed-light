import PracticeCore
import SwiftUI

/// The next step on the way to the whole song.
struct StepButton: View {
    /// What the drummer practices.
    let model: PracticeModel
    /// Tells whether the button stands beside other controls.
    let isWide: Bool

    /// Tells whether the step waits for the next round.
    private var isQueued: Bool { model.session.queuedStep != nil }
    /// Tells whether the drummer plays the whole song.
    private var isSong: Bool { model.session.stage == .song }

    var body: some View {
        let wording: PracticeWording = .init(session: model.session)
        FilledButton(
            title: wording.stepTitle,
            detail: wording.stepDetail,
            color: isSong ? .highlight : .success,
            wordColor: isQueued ? .ink : isSong ? .inkOnHighlight : .inkOnSuccess,
            isWide: isWide,
            isWaiting: isQueued
        ) { model.send(.confirm) }
        .accessibilityIdentifier("step")
    }
}
