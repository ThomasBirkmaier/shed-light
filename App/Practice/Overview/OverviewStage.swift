import PracticeCore
import SwiftUI

/// The whole song on the practice screen, in the place of the notes.
struct OverviewStage: UIViewRepresentable {
    /// What the drummer practices.
    let model: PracticeModel
    /// The state of the overview.
    let overview: OverviewModel

    /// Everything that decides how the overview looks.
    private var content: OverviewContent {
        let song: Song = model.session.song
        let wording: PracticeWording = .init(session: model.session)
        return OverviewContent(
            picture: model.picture,
            version: model.pictureVersion,
            sections: song.sections.map { section in
                OverviewContent.Section(
                    name: wording.name(of: section),
                    bars: section.bars,
                    groove: section.groove
                )
            },
            barsPerLine: overview.barsPerLine,
            selection: overview.selection
        )
    }

    func makeUIView(context _: Context) -> OverviewView {
        let view: OverviewView = .init()
        view.follow = { [model] time in model.follow(at: time) }
        view.send = { [model] gesture in model.handle(gesture) }
        view.pressed = { [model] gesture in model.handle(gesture) }
        view.accessibilityIdentifier = "overview"
        return view
    }

    func updateUIView(_ view: OverviewView, context: Context) {
        view.hasMotion = !context.environment.accessibilityReduceMotion
        view.content = content
    }
}
