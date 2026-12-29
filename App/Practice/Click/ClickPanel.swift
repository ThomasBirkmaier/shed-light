import PracticeCore
import SwiftUI

/// The settings for the click in a panel over the practice screen; a tap beside it closes it.
struct ClickPanel: View {
    /// The measures of the panel in points unless a comment says otherwise.
    private enum Metrics {
        /// The least width of a column in which a name has room beside its choices, and the largest one.
        static let leastWidth: CGFloat = 245
        static let columnWidth: CGFloat = 400
        static let columnSpacing: CGFloat = 24
        static let padding: CGFloat = 18
        static let verticalPadding: CGFloat = 8
        /// The space between the groups of an upright panel.
        static let groupSpace: CGFloat = 10
        static let radius: CGFloat = 26
        /// The opacity of the color of the stage that lies on the glass.
        static let veil: Double = 0.4
        /// The size from which the panel grows when it opens.
        static let closedScale: CGFloat = 0.97
    }

    /// What the panel offers before the first beat.
    private static let countIns: [Choice<Int>] = [
        Choice(title: "Off", value: 0),
        Choice(title: "1 bar", value: 1),
        // swiftlint:disable:next no_magic_numbers - The number is the choice itself.
        Choice(title: "2 bars", value: 2)
    ]

    /// What the panel offers between the beats.
    private static let offbeats: [Choice<OffbeatClick>] = [
        Choice(title: OffbeatClick.never.rawValue, value: .never),
        Choice(title: OffbeatClick.whenSlow.rawValue, value: .whenSlow),
        Choice(title: OffbeatClick.always.rawValue, value: .always)
    ]

    /// What the panel offers for the click before a new section.
    private static let announcements: [Choice<SectionAnnouncement>] = [
        Choice(title: "Off", value: .silent),
        Choice(title: "1 bar", value: .lastBars(1)),
        // swiftlint:disable:next no_magic_numbers - The number is the choice itself.
        Choice(title: "2 bars", value: .lastBars(2)),
        Choice(title: "MIDI file", value: .asWritten)
    ]

    /// The state of the app.
    @Bindable var app: AppModel
    /// What the drummer practices.
    let model: PracticeModel
    /// Tells whether the iPhone lies on its side.
    let isWide: Bool
    /// The corner of the screen in which the panel stands.
    let corner: Alignment
    /// The least space around the panel, in which a tap closes it as well.
    let space: CGFloat
    /// Closes the panel.
    let close: () -> Void

    var body: some View {
        // The panel lies over an empty view, because it must not make the practice screen wider than the display.
        Color.clear
            .contentShape(.rect)
            .onTapGesture(perform: close)
            .accessibilityHidden(true)
            .overlay(alignment: corner) { panel }
            .transition(
                OpacityTransition()
                    .combined(
                        with: ScaleTransition(
                            Metrics.closedScale,
                            anchor: corner == .bottomLeading ? .bottomLeading : .bottomTrailing
                        )
                    )
            )
    }

    /// The panel with some space around it.
    ///
    /// It is as high as its content, and scrolls only if the screen is too low for it.
    private var panel: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
                .scrollIndicators(.hidden)
        }
        .foregroundStyle(.ink)
        // The notes need the room beside the panel, so its text keeps its size like the text of the notes.
        .dynamicTypeSize(.large)
        .clipShape(.rect(cornerRadius: Metrics.radius))
        // The notes shine through, so it is plain that the panel lies over them and goes away again. The veil keeps
        // the pale words readable over bright notes.
        .background(.stage.opacity(Metrics.veil), in: .rect(cornerRadius: Metrics.radius))
        .glassEffect(.regular, in: .rect(cornerRadius: Metrics.radius))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Click")
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, close)
        .padding(space)
    }

    /// How the click sounds.
    private var sounds: some View {
        VStack(spacing: Metrics.groupSpace) {
            ClickVoiceSection(title: "First beat", voice: $app.settings.sound.firstBeat) {
                app.studio?.tryClick(isFirstBeat: true)
            }
            ClickVoiceSection(title: "Other beats", voice: $app.settings.sound.otherBeats) {
                app.studio?.tryClick(isFirstBeat: false)
            }
        }
    }

    /// When the click plays.
    private var moments: some View {
        VStack(spacing: 0) {
            SettingRow(name: "Count-in", info: nil) {
                ChoiceControl(
                    choices: Self.countIns,
                    chosen: model.session.settings.countInBars
                ) { bars in model.set(\.countInBars, to: bars) }
            }
            SettingRow(
                name: "Offbeats",
                info: "A click halfway between two beats. “When slow” plays it only below about 90 BPM."
            ) {
                ChoiceControl(
                    choices: Self.offbeats,
                    chosen: app.settings.sound.offbeats
                ) { rule in app.settings.sound.offbeats = rule }
            }
            SettingRow(
                name: "New section",
                info: """
                    In the last bars before a new section, every beat sounds like a first beat. “MIDI file” \
                    does this only where the file has bars of one beat.
                    """
            ) {
                ChoiceControl(
                    choices: Self.announcements,
                    chosen: model.session.settings.announcement
                ) { announcement in model.set(\.announcement, to: announcement) }
            }
        }
    }

    /// The settings: in two columns if the iPhone lies on its side and has room for them, else below each other.
    @ViewBuilder private var content: some View {
        let rows: AnyLayout = .init(VStackLayout(spacing: Metrics.groupSpace))
        if isWide {
            ViewThatFits(in: .horizontal) {
                settings(in: AnyLayout(HStackLayout(alignment: .top, spacing: Metrics.columnSpacing)))
                settings(in: rows)
            }
        } else {
            settings(in: rows)
        }
    }

    /// The settings in a layout.
    private func settings(in layout: AnyLayout) -> some View {
        layout {
            Group {
                sounds
                moments
            }
            .frame(idealWidth: Metrics.leastWidth, maxWidth: Metrics.columnWidth)
        }
        .padding(.horizontal, Metrics.padding)
        .padding(.vertical, Metrics.verticalPadding)
    }
}
