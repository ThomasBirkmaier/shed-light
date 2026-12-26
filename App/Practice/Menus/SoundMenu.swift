import PracticeCore
import SwiftUI

/// The settings for the levels and for the click.
struct SoundMenu: View {
    /// The number of parts in which the drummer reads the loudness.
    private static let percent: Double = 100

    /// What the menu offers for the click before a new part.
    private static let announcements: [Choice<SectionAnnouncement>] = [
        Choice(title: "As in the MIDI", value: .asWritten),
        Choice(title: "1 bar", value: .lastBars(1)),
        // swiftlint:disable:next no_magic_numbers - The number is the choice itself.
        Choice(title: "2 bars", value: .lastBars(2)),
        Choice(title: "None", value: .silent)
    ]

    /// The state of the app.
    @Bindable var app: AppModel
    /// What the drummer practices.
    let model: PracticeModel

    /// How the click announces a new section.
    private var announcement: SectionAnnouncement { model.session.settings.announcement }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            level("Click", of: $app.settings.sound.click)
            level("Drums", of: $app.settings.sound.drums)
            level("Band", of: $app.settings.sound.band)
            ClickVoiceSection(title: "Beat 1", voice: $app.settings.sound.firstBeat) {
                app.studio?.tryClick(isFirstBeat: true)
            }
            ClickVoiceSection(title: "Other beats", voice: $app.settings.sound.otherBeats) {
                app.studio?.tryClick(isFirstBeat: false)
            }
            MenuHeading(title: "Before a new part")
            ChoiceControl(choices: Self.announcements, chosen: announcement) { announcement in
                model.set(\.announcement, to: announcement)
            }
            Divider()
            SettingRow(name: "Between the beats") {
                ChoiceControl(
                    choices: OffbeatClick.allCases.map { rule in Choice(title: rule.rawValue, value: rule) },
                    chosen: app.settings.sound.offbeats
                ) { rule in app.settings.sound.offbeats = rule }
            }
            MenuNote(
                text: """
                    As in the MIDI: bars of a single quarter note turn into high clicks. \
                    1 or 2 bars: the app announces every new part with high clicks in the bars before it.
                    """
            )
        }
    }

    /// A slider for a loudness.
    private func level(_ name: String, of value: Binding<Double>) -> some View {
        SliderRow(
            name: name,
            value: value,
            range: 0...1,
            text: String(Int((value.wrappedValue * Self.percent).rounded()))
        ) {
            // The new level already sounds while the finger moves.
        }
    }
}
