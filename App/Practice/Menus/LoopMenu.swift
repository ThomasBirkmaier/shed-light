import PracticeCore
import SwiftUI

/// The settings for the loop.
struct LoopMenu: View {
    /// What the menu offers for the drums of the recording.
    private static let drums: [Choice<DrumPlayback>] = [
        Choice(title: "On", value: .always),
        Choice(title: "Off", value: .never),
        Choice(title: "Every other round", value: .alternating)
    ]
    /// What the menu offers for the time after some rounds.
    private static let automation: [Choice<LoopAutomation>] = [
        Choice(title: "Keep going", value: .off),
        Choice(title: "Next fill", value: .next),
        Choice(title: "+\(Tempo.step)%", value: .faster)
    ]
    /// What the menu offers for the count-in.
    private static let countIn: [Choice<CountInRule>] = [
        Choice(title: "Never", value: .never),
        Choice(title: "Start", value: .onStart),
        Choice(title: "New tempo", value: .onChange),
        Choice(title: "Always", value: .everyRound)
    ]
    /// What the menu offers for long rests.
    private static let rests: [Choice<Bool>] = [
        Choice(title: "Skip", value: true),
        Choice(title: "Play", value: false)
    ]
    /// What the menu offers for the end of the song.
    private static let repeats: [Choice<Bool>] = [
        Choice(title: "Stop", value: false),
        Choice(title: "Start over", value: true)
    ]

    /// What the drummer practices.
    let model: PracticeModel

    /// The settings that hold.
    private var settings: PracticeSettings { model.session.settings }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            SettingRow(name: "Bars before") {
                control(\.leadBars, PracticeSettings.leadChoices.map(Self.count))
            }
            SettingRow(name: "Bars after") {
                control(\.tailBars, PracticeSettings.tailChoices.map(Self.count))
            }
            SettingRow(name: "Drums") { control(\.drums, Self.drums) }
            SettingRow(name: "After 4 rounds") { control(\.automation, Self.automation) }
            SettingRow(name: "Count-in") { control(\.countIn, Self.countIn) }
            SettingRow(name: "Rests of 4 bars") { control(\.skipsRests, Self.rests) }
            SettingRow(name: "End of the song") { control(\.repeatsSong, Self.repeats) }
            MenuNote(
                text: """
                    The bars before and after count for fills. With 0, the next round starts at once. \
                    Your own loops play exactly the bars that you marked.
                    """
            )
        }
    }

    /// Offers a number of bars.
    private static func count(_ count: Int) -> Choice<Int> {
        Choice(title: String(count), value: count)
    }

    /// A control for one of the settings.
    private func control<Value: Hashable>(
        _ setting: WritableKeyPath<PracticeSettings, Value>,
        _ choices: [Choice<Value>]
    ) -> some View {
        ChoiceControl(choices: choices, chosen: settings[keyPath: setting]) { value in
            model.set(setting, to: value)
        }
    }
}
