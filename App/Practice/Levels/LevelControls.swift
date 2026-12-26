import SwiftUI

/// The loudness of each part of the sound on an upright iPhone, with the way to the settings for the click.
struct LevelControls: View {
    /// The measures in points.
    private enum Metrics {
        /// The space between two bars.
        static let spacing: CGFloat = 22
        /// The space between the bar for the click and the button for its settings, so that no finger hits the button
        /// by accident.
        static let buttonSpace: CGFloat = 15
        static let buttonWidth: CGFloat = 44
        static let buttonHeight: CGFloat = 52
        /// How far the button reaches beyond its sign, which ends where the bars end above it.
        static let overhang: CGFloat = 11
    }

    /// The state of the app.
    @Bindable var app: AppModel
    /// Knows on which control a finger lies.
    let held: HeldValueModel
    /// Opens the settings for the click, or closes them.
    let switchClick: () -> Void

    var body: some View {
        HStack(spacing: Metrics.buttonSpace) {
            HStack(spacing: Metrics.spacing) {
                ForEach(app.levelParts, id: \.self) { part in
                    LevelControl(
                        part: part,
                        level: $app.settings.sound[dynamicMember: part.level],
                        held: held
                    )
                }
            }
            ClickButton(toggle: switchClick)
                .frame(width: Metrics.buttonWidth, height: Metrics.buttonHeight)
                .padding(.trailing, -Metrics.overhang)
        }
    }
}
