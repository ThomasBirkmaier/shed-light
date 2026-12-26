import SwiftUI

/// The settings for one kind of click.
struct ClickVoiceSection: View {
    /// The number of hertz between two pitches that the slider offers.
    private static let pitchStep: Double = 10
    /// The number of parts in which the drummer reads the loudness.
    private static let percent: Double = 100

    /// The name of the click.
    let title: String
    /// The sound of the click.
    @Binding var voice: ClickVoice
    /// Lets the drummer hear the click.
    let listen: () -> Void

    var body: some View {
        PanelHeading(title: title)
        ChoiceControl(
            choices: ClickTimbre.allCases.map { timbre in Choice(title: timbre.rawValue, value: timbre) },
            chosen: voice.timbre
        ) { timbre in
            voice.timbre = timbre
            listen()
        }
        SliderRow(
            name: "Pitch",
            value: $voice.pitch,
            range: ClickVoice.pitches,
            text: "\(Int((voice.pitch / Self.pitchStep).rounded() * Self.pitchStep)) Hz",
            finish: listen
        )
        SliderRow(
            name: "Volume",
            value: $voice.level,
            range: 0...1,
            text: String(Int((voice.level * Self.percent).rounded())),
            finish: listen
        )
    }
}
