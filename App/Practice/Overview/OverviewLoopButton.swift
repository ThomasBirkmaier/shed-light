import PracticeCore
import SwiftUI

/// The button that plays the marked bars in a loop.
struct OverviewLoopButton: View {
    /// What the drummer practices.
    let model: PracticeModel
    /// The state of the overview.
    let overview: OverviewModel
    /// Tells whether the button stands beside other controls.
    let isWide: Bool

    var body: some View {
        if let bars: ClosedRange<Int> = overview.selection {
            FilledButton(
                title: overview.isLoop(of: model.session) && model.session.isPlaying ? "Notes" : "Loop",
                detail: bars.count.counting("bar"),
                color: .highlight,
                wordColor: .inkOnHighlight,
                isWide: isWide
            ) { model.playMarkedBars() }
            .accessibilityIdentifier("loop-bars")
        }
    }
}
