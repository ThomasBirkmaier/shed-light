import PracticeCore
import SwiftUI

/// The settings that hold for every song; those for the click stand on the practice screen.
struct SettingsScreen: View {
    /// The measures of the page in points.
    private enum Metrics {
        static let titleTracking: CGFloat = -1
        static let titleSpace: CGFloat = 16
        static let columnSpace: CGFloat = 44
    }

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

    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// Tells whether the iPhone lies on its side, so that the settings stand in two columns.
    private var isWide: Bool { verticalSizeClass == .compact }

    /// How much later the sound of the present device arrives than the system knows, in words.
    private var delay: String? {
        guard let device: OutputDevice = app.studio?.device else {
            return nil
        }
        return app.settings.isUnmatched(device)
            ? "Not measured"
            : "\(Int((app.settings.extraDelay(of: device) * Self.milliseconds).rounded())) ms"
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                if !isWide {
                    Text("Settings")
                        .textSize(Theme.TextSize.page, weight: .semibold)
                        .tracking(Metrics.titleTracking)
                        .padding(.bottom, Metrics.titleSpace)
                        .accessibilityAddTraits(.isHeader)
                }
                // One structure for both ways to hold the iPhone keeps an open explanation.
                layout {
                    VStack(alignment: .leading, spacing: 0) {
                        notes
                        GroupLine()
                        screen
                    }
                    if !isWide {
                        GroupLine()
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        sound
                        GroupLine()
                        songs
                        GroupLine()
                        help
                    }
                }
                SettingsFooter(app: app)
            }
            .padding(.horizontal, Theme.screenMargin)
        }
        .scrollIndicators(.hidden)
        .background(.stage)
        .foregroundStyle(.ink)
        .limitedTextSize()
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        // The title stands large on the page of an upright iPhone already.
        .toolbar(removing: isWide ? nil : .title)
    }

    /// Puts the groups side by side on an iPhone on its side, and below each other otherwise.
    private var layout: AnyLayout {
        isWide
            ? AnyLayout(HStackLayout(alignment: .top, spacing: Metrics.columnSpace))
            : AnyLayout(VStackLayout(alignment: .leading, spacing: 0))
    }

    /// The settings for the notes.
    @ViewBuilder private var notes: some View {
        StyleControl(chosen: app.settings.style) { style in app.settings.style = style }
        if let practice: PracticeModel = app.practice {
            SettingRow(
                name: "Visible notes",
                info: """
                    Hide notes to learn a song by heart. “Fills” shows only bars with a fill, “Bars” only the \
                    sections and their bars, and “None” only the beats.
                    """
            ) {
                ChoiceControl(choices: Self.shownNotes, chosen: practice.session.settings.notation) { aid in
                    practice.set(\.notation, to: aid)
                }
            }
        }
    }

    /// The settings for the look of the whole app.
    @ViewBuilder private var screen: some View {
        SettingRow(name: "Appearance", info: nil) {
            ChoiceControl(
                choices: Brightness.allCases.map { brightness in
                    Choice(title: brightness.rawValue, value: brightness)
                },
                chosen: app.settings.brightness
            ) { brightness in app.settings.brightness = brightness }
        }
        SettingRow(name: "Rotation", info: nil) {
            ChoiceControl(
                choices: [Choice(title: "Auto", value: false), Choice(title: "Landscape", value: true)],
                chosen: app.settings.staysOnItsSide
            ) { staysOnItsSide in app.settings.staysOnItsSide = staysOnItsSide }
        }
        SettingRow(
            name: "Keep screen on",
            info: """
                “In pauses too” works while the notes are open. It needs more battery.
                """
        ) {
            ChoiceControl(
                choices: [
                    Choice(title: "While playing", value: false), Choice(title: "In pauses too", value: true)
                ],
                chosen: app.settings.keepsScreenOn
            ) { keepsScreenOn in app.settings.keepsScreenOn = keepsScreenOn }
        }
    }

    /// The settings for the sound.
    @ViewBuilder private var sound: some View {
        if let practice: PracticeModel = app.practice {
            SettingRow(
                name: "Loudness",
                info: """
                    “Equal” makes all songs equally loud, as far as their peaks allow. To change a single one, \
                    open its page and pull the bar under “Loudness”.
                    """
            ) {
                ChoiceControl(
                    choices: [
                        Choice(title: "Equal", value: true), Choice(title: "As recorded", value: false)
                    ],
                    chosen: practice.session.settings.matchesLoudness
                ) { isEqual in practice.set(\.matchesLoudness, to: isEqual) }
            }
        }
        link("Match picture to sound", detail: delay, to: .sync)
        link("Drum map", detail: nil, to: .drumMap(nil))
    }

    /// The settings for the songs.
    @ViewBuilder private var songs: some View {
        RepeatControl(
            app: app,
            kind: "List",
            info: """
                After a song from an album or a playlist, the next one plays. “List” starts again after the \
                last one, and “One song” plays the same song again.
                """
        )
        link("Folder in iCloud Drive", detail: app.keeper?.summary, to: .folder(nil))
    }

    /// What helps a drummer to use the app.
    @ViewBuilder private var help: some View {
        if app.practice != nil {
            SettingRow(name: "Gestures", info: nil) {
                Button("Show", action: app.openHints)
                    .buttonStyle(PillButtonStyle(isFilled: false))
            }
        }
        SettingRow(
            name: "Foot pedal",
            info: """
                A Bluetooth pedal for turning pages works while the notes are open. The space bar starts and \
                stops the song, left and right go to another section or to other bars, and up and down change \
                the tempo.
                """
        ) {
            Text("Bluetooth")
                .textSize(Theme.TextSize.choice)
                .foregroundStyle(.mutedInk)
        }
    }

    /// A row that leads to another page.
    private func link(_ title: String, detail: String?, to page: LibraryPage) -> some View {
        NavigationLink(value: page) { WayRow(title: title, detail: detail) }
            .buttonStyle(.plain)
    }
}
