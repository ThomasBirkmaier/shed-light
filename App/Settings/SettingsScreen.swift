import Notation
import PracticeCore
import SwiftUI

/// The settings that hold for every song; those for the click stand on the practice screen.
struct SettingsScreen: View {
    /// The largest width of the settings in points, so that a name and its control stay together.
    private static let largestWidth: CGFloat = 520
    /// The number of milliseconds in a second.
    private static let milliseconds: Double = 1_000

    /// Which notes the drummer sees; fewer notes train the memory.
    private static let shownNotes: [Choice<NotationAid>] = [
        Choice(title: "All", value: .everything),
        Choice(title: "Fills", value: .fills),
        Choice(title: "Bars", value: .structure),
        Choice(title: "None", value: .memory)
    ]

    /// The state of the app.
    let app: AppModel

    /// Tells whether the screen shows how smoothly the notes run.
    @State private var showsQuality: Bool = false

    /// The kind of the device that the drummer listens with.
    private var soundName: String {
        app.studio?.device?.isWireless == true ? "Bluetooth headphones" : "Sound output"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 0) {
                look
                if let practice: PracticeModel = app.practice {
                    notes(of: practice)
                    fills(of: practice)
                }
                PanelHeading(title: "Sound")
                link("Match picture to sound", detail: soundName, to: .sync)
                link("Drum map for all songs", detail: nil, to: .drumMap(nil))
                PanelHeading(title: "About")
                link("Licenses", detail: nil, to: .licenses)
                build
            }
            .frame(maxWidth: Self.largestWidth)
            .padding(.horizontal, Theme.screenMargin)
            .frame(maxWidth: .infinity)
        }
        .background(.stage)
        .foregroundStyle(.ink)
        .navigationTitle("Settings")
    }

    /// The settings for the look of the whole app.
    @ViewBuilder private var look: some View {
        PanelHeading(title: "Screen")
        SettingRow(name: "Appearance") {
            ChoiceControl(
                choices: Brightness.allCases.map { brightness in
                    Choice(title: brightness.rawValue, value: brightness)
                },
                chosen: app.settings.brightness
            ) { brightness in app.settings.brightness = brightness }
        }
        SettingRow(name: "Rotation") {
            ChoiceControl(
                choices: [Choice(title: "Auto", value: false), Choice(title: "Landscape", value: true)],
                chosen: app.settings.staysOnItsSide
            ) { staysOnItsSide in app.settings.staysOnItsSide = staysOnItsSide }
        }
    }

    /// The version of the app; a tap shows how smoothly the notes run.
    @ViewBuilder private var build: some View {
        Button {
            showsQuality.toggle()
        } label: {
            note("ShedLoop, \(InstalledBuild(bundle: .main).words)")
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows how smoothly the notes run")
        if showsQuality, let practice: PracticeModel = app.practice {
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                note(quality(of: practice.frames))
            }
        }
    }

    /// Returns how smoothly the notes ran and how far the app moves them for the sound.
    private func quality(of frames: FrameMeter) -> String {
        let delay: Int = .init(((app.studio?.delay ?? 0) * Self.milliseconds).rounded())
        return """
            Notes: \(Int(frames.framesPerSecond.rounded())) pictures per second, \(frames.lateCount) of \
            \(frames.frameCount) late. Sound: \(delay) ms on its way.
            """
    }

    /// The settings for the notes.
    @ViewBuilder
    private func notes(of practice: PracticeModel) -> some View {
        PanelHeading(title: "Notes")
        SettingRow(name: "Style") {
            ChoiceControl(
                choices: NotationStyle.allCases.map { style in Choice(title: style.rawValue, value: style) },
                chosen: app.settings.style
            ) { style in app.settings.style = style }
        }
        SettingRow(name: "Show") {
            ChoiceControl(choices: Self.shownNotes, chosen: practice.session.settings.notation) { aid in
                practice.set(\.notation, to: aid)
            }
        }
    }

    /// The settings for the bars around a fill.
    @ViewBuilder
    private func fills(of practice: PracticeModel) -> some View {
        PanelHeading(title: "Loops around a fill")
        SettingRow(name: "Bars before") {
            ChoiceControl(
                choices: choices(PracticeSettings.leadChoices, and: practice.session.settings.leadBars),
                chosen: practice.session.settings.leadBars
            ) { count in practice.set(\.leadBars, to: count) }
        }
        SettingRow(name: "Bars after") {
            ChoiceControl(
                choices: choices(PracticeSettings.tailChoices, and: practice.session.settings.tailBars),
                chosen: practice.session.settings.tailBars
            ) { count in practice.set(\.tailBars, to: count) }
        }
    }

    /// Returns the usual numbers of bars together with the present one, which a finger on the song line can set freely.
    private func choices(_ counts: [Int], and present: Int) -> [Choice<Int>] {
        Set(counts).union([present]).sorted().map { count in Choice(title: String(count), value: count) }
    }

    /// A row that leads to another screen.
    private func link(_ title: String, detail: String?, to page: LibraryPage) -> some View {
        VStack(spacing: 0) {
            NavigationLink(value: page) {
                HStack(spacing: Theme.spacing) {
                    Text(title)
                        .font(.system(size: Theme.TextSize.body))
                    Spacer(minLength: Theme.spacing)
                    if let detail: String {
                        Text(detail)
                            .font(.system(size: Theme.TextSize.detail))
                            .foregroundStyle(.mutedInk)
                    }
                    Image(systemName: "chevron.right")
                        .font(.system(size: Theme.TextSize.choice))
                        .foregroundStyle(.mutedInk)
                        .accessibilityHidden(true)
                }
                .lineLimit(1)
                .frame(minHeight: Theme.touchSize)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            Divider()
        }
    }

    /// A line of small words.
    private func note(_ text: String) -> some View {
        Text(text)
            .font(.system(size: Theme.TextSize.choice))
            .foregroundStyle(.mutedInk)
            .frame(maxWidth: .infinity, minHeight: Theme.touchSize, alignment: .leading)
    }
}
