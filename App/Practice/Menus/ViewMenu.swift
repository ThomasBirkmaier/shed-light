import Notation
import PracticeCore
import SwiftUI

/// The settings for the look of the notes.
struct ViewMenu: View {
    /// The number of milliseconds in a second.
    private static let milliseconds: Double = 1_000

    /// The state of the app.
    let app: AppModel
    /// What the drummer practices.
    let model: PracticeModel
    /// Opens the measurement of how late the sound arrives.
    let matchSound: () -> Void

    /// Tells whether the menu shows how smoothly the notes run.
    @State private var showsQuality: Bool = false

    /// The kind of the device that the drummer listens with.
    private var soundName: String { app.studio?.device?.isWireless == true ? "Bluetooth" : "Sound" }

    /// How smoothly the notes ran and how far the app moves them for the sound.
    private var quality: String {
        let frames: FrameMeter = model.frames
        let delay: Int = .init(((app.studio?.delay ?? 0) * Self.milliseconds).rounded())
        return """
            Notes: \(Int(frames.framesPerSecond.rounded())) pictures per second, \(frames.lateCount) of \
            \(frames.frameCount) late. Sound: \(delay) ms on its way.
            """
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            styles
            barCounts
            shownNotes
            screen
            SettingRow(name: soundName) {
                WordButton(title: "Sync", isActive: true, action: matchSound)
            }
            Button {
                showsQuality.toggle()
            } label: {
                MenuNote(text: "ShedLoop, \(InstalledBuild(bundle: .main).words)")
                    .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Shows how smoothly the notes run")
            if showsQuality {
                TimelineView(.periodic(from: .now, by: 1)) { _ in
                    MenuNote(text: quality)
                }
            }
        }
    }

    /// The styles in which the notes can stand.
    private var styles: some View {
        SettingRow(name: "Notes") {
            ChoiceControl(
                choices: NotationStyle.allCases.map { style in Choice(title: style.rawValue, value: style) },
                chosen: app.settings.style
            ) { style in app.settings.style = style }
        }
    }

    /// The number of bars that stand in the row.
    private var barCounts: some View {
        SettingRow(name: "Bars per line") {
            ChoiceControl(
                choices: [Choice(title: "Auto", value: nil)]
                    + NotesContent.barCounts.map { count in Choice(title: String(count), value: count) },
                chosen: app.settings.barsPerRow
            ) { count in app.settings.barsPerRow = count }
        }
    }

    /// The notes that the drummer sees; fewer notes train the memory.
    private var shownNotes: some View {
        SettingRow(name: "Show") {
            ChoiceControl(
                choices: [
                    Choice(title: "All", value: NotationAid.everything),
                    Choice(title: "Fills", value: .fills),
                    Choice(title: "Bars", value: .structure),
                    Choice(title: "None", value: .memory)
                ],
                chosen: model.session.settings.notation
            ) { aid in model.set(\.notation, to: aid) }
        }
    }

    /// Whether the screen turns with the iPhone.
    private var screen: some View {
        SettingRow(name: "Rotation") {
            ChoiceControl(
                choices: [Choice(title: "Auto", value: false), Choice(title: "Landscape", value: true)],
                chosen: app.settings.staysOnItsSide
            ) { staysOnItsSide in app.settings.staysOnItsSide = staysOnItsSide }
        }
    }
}
