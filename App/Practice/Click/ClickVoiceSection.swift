import SwiftUI

/// The settings for one kind of click: what it sounds like, and below that how high and how loud it is.
struct ClickVoiceSection: View {
    /// The space between the two bars in points.
    private static let barSpace: CGFloat = 24
    /// The number of hertz between two pitches that the drummer reads.
    private static let pitchStep: Double = 10
    /// The number of parts in which the drummer reads the loudness.
    private static let percent: Double = 100
    /// The change with one step of VoiceOver, as a part of a bar.
    private static let step: Double = 0.05

    /// The name of the click.
    let title: String
    /// The sound of the click.
    @Binding var voice: ClickVoice
    /// Lets the drummer hear the click.
    let listen: () -> Void

    /// The distance between the lowest and the highest pitch in hertz.
    private var pitchRange: Double { ClickVoice.pitches.upperBound - ClickVoice.pitches.lowerBound }

    var body: some View {
        VStack(spacing: 0) {
            SettingRow(name: title, info: nil) {
                ChoiceControl(
                    choices: ClickTimbre.allCases.map { timbre in
                        Choice(title: timbre.rawValue, value: timbre)
                    },
                    chosen: voice.timbre
                ) { timbre in
                    voice.timbre = timbre
                    listen()
                }
            }
            HStack(spacing: Self.barSpace) {
                pitch
                volume
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(title)
    }

    /// How high the click is.
    private var pitch: some View {
        ValueControl(
            name: "Pitch",
            share: (voice.pitch - ClickVoice.pitches.lowerBound) / pitchRange,
            notch: nil,
            text: "\(Int((voice.pitch / Self.pitchStep).rounded() * Self.pitchStep)) Hz",
            step: Self.step,
            change: { share in voice.pitch = ClickVoice.pitches.lowerBound + share * pitchRange },
            finish: listen
        )
    }

    /// How loud the click is.
    private var volume: some View {
        ValueControl(
            name: "Volume",
            share: voice.level,
            notch: nil,
            text: String(Int((voice.level * Self.percent).rounded())),
            step: Self.step,
            change: { share in voice.level = share },
            finish: listen
        )
    }
}
