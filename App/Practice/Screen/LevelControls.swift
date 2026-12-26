import SwiftUI

/// The loudness of the song and of the click.
struct LevelControls: View {
    /// The space between two bars on an upright iPhone, in points.
    private static let spacing: CGFloat = 22

    /// The state of the app.
    @Bindable var app: AppModel
    /// Shows the loudness beside the finger.
    let bubble: BubbleModel
    /// Tells whether the iPhone lies on its side.
    let isWide: Bool

    var body: some View {
        HStack(spacing: isWide ? 0 : Self.spacing) {
            LevelControl(name: "Song", isWide: isWide, level: $app.settings.sound.band, bubble: bubble)
            LevelControl(name: "Click", isWide: isWide, level: $app.settings.sound.click, bubble: bubble)
        }
    }
}
