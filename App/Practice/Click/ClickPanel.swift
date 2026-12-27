import PracticeCore
import SwiftUI

/// The settings for the click in a panel over the practice screen; a tap beside it closes it.
struct ClickPanel: View {
    /// The measures of the panel in points unless a comment says otherwise.
    private enum Metrics {
        /// The width of a column of settings.
        static let columnWidth: CGFloat = 294
        static let columnSpacing: CGFloat = 36
        static let padding: CGFloat = 18
        static let radius: CGFloat = 22
        static let shadowRadius: CGFloat = 25
        static let shadowDistance: CGFloat = 16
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
    private static let offbeats: [Choice<OffbeatClick>] = OffbeatClick.allCases.map { rule in
        Choice(title: rule.rawValue, value: rule)
    }

    /// What the panel offers for the click before a new section.
    private static let announcements: [Choice<SectionAnnouncement>] = [
        Choice(title: "From MIDI file", value: .asWritten),
        Choice(title: "1 bar", value: .lastBars(1)),
        // swiftlint:disable:next no_magic_numbers - The number is the choice itself.
        Choice(title: "2 bars", value: .lastBars(2)),
        Choice(title: "Off", value: .silent)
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
                .frame(width: width)
        }
        .foregroundStyle(.ink)
        .background {
            RoundedRectangle(cornerRadius: Metrics.radius)
                .fill(.panel)
                .stroke(.hairline)
                .shadow(color: .shadow, radius: Metrics.shadowRadius, y: Metrics.shadowDistance)
        }
        .clipShape(.rect(cornerRadius: Metrics.radius))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Click")
        .accessibilityAddTraits(.isModal)
        .accessibilityAction(.escape, close)
        .padding(space)
    }

    /// The width of the whole panel.
    private var width: CGFloat {
        let padding: CGFloat = Metrics.padding + Metrics.padding
        return isWide
            ? Metrics.columnWidth + Metrics.columnSpacing + Metrics.columnWidth + padding
            : Metrics.columnWidth + padding
    }

    /// How the click sounds.
    private var sounds: some View {
        VStack(spacing: 0) {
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
            PanelHeading(title: "When it plays")
            SettingRow(name: "Count-in") {
                ChoiceControl(
                    choices: Self.countIns,
                    chosen: model.session.settings.countInBars
                ) { bars in model.set(\.countInBars, to: bars) }
            }
            SettingRow(name: "Offbeats") {
                ChoiceControl(
                    choices: Self.offbeats,
                    chosen: app.settings.sound.offbeats
                ) { rule in app.settings.sound.offbeats = rule }
            }
            SettingRow(name: "New section") {
                ChoiceControl(
                    choices: Self.announcements,
                    chosen: model.session.settings.announcement
                ) { announcement in model.set(\.announcement, to: announcement) }
            }
        }
    }

    /// The settings: in two columns if the iPhone lies on its side, else below each other.
    private var content: some View {
        let layout: AnyLayout =
            isWide
            ? AnyLayout(HStackLayout(alignment: .top, spacing: Metrics.columnSpacing))
            : AnyLayout(VStackLayout(spacing: 0))
        return layout {
            sounds.frame(width: Metrics.columnWidth)
            moments.frame(width: Metrics.columnWidth)
        }
        .padding(.horizontal, Metrics.padding)
        .padding(.bottom, Theme.spacing)
    }
}
