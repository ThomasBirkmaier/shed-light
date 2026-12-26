import PracticeCore
import SwiftUI

/// The choice of how much of the song the drummer practices at once.
struct StageTabs: View {
    /// The width of the line under the chosen stage.
    private static let lineWidth: CGFloat = 26
    /// The height of that line.
    private static let lineHeight: CGFloat = 3

    /// What the drummer practices.
    let model: PracticeModel

    /// The words for the state of practicing.
    private var wording: PracticeWording { PracticeWording(session: model.session) }
    /// The stages that the song offers.
    private var stages: [PracticeStage] {
        PracticeStage.allCases.filter { stage in
            model.session.spot != nil || stage == .section || stage == .song
        }
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(stages, id: \.self) { stage in
                let isChosen: Bool = stage == model.session.stage
                WordButton(title: wording.name(of: stage), isActive: isChosen) {
                    model.send(.setStage(stage))
                }
                .overlay(alignment: .bottom) {
                    Capsule()
                        .fill(.ink)
                        .frame(width: Self.lineWidth, height: Self.lineHeight)
                        .opacity(isChosen ? 1 : 0)
                        .padding(.bottom, Theme.smallSpacing)
                }
                .accessibilityAddTraits(isChosen ? .isSelected : [])
                .accessibilityIdentifier("stage-\(stage.rawValue)")
                .frame(maxWidth: .infinity)
            }
        }
    }
}
