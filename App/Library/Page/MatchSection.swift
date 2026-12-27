import PracticeCore
import SwiftUI

/// How the notes of the open song lie against its recording: in a sentence, in a picture, and to change.
struct MatchSection: View {
    /// The measures in points.
    private enum Metrics {
        static let wideHeight: CGFloat = 164
        static let stepsSpace: CGFloat = 8
    }

    /// The height of the picture on an upright iPhone in points.
    static let height: CGFloat = 264

    /// The state of the app.
    let app: AppModel
    /// The song.
    let song: LibrarySong
    /// The song on the screen, which is this one.
    let practice: PracticeModel

    /// Joins the picture with the sound.
    @State private var model: MatchModel?
    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// Tells whether the iPhone lies on its side.
    private var isWide: Bool { verticalSizeClass == .compact }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if let words: PlacementWords = model?.words ?? .init(practice.session.song.placement) {
                LibraryHeading(title: "Notes and recording")
                OfferLine(warning: words.warning, text: words.text, offer: words.offer?.rawValue) {
                    if let offer: PlacementWords.Offer = words.offer {
                        model?.accept(offer)
                    }
                }
                if let model: MatchModel {
                    MatchPicture(model: model, soundName: app.hasDrumRecording(song.id) ? "Drums" : "Song")
                        .frame(height: isWide ? Metrics.wideHeight : Self.height)
                        .overlay(alignment: .topTrailing) {
                            // The ground lies on the picture, which hears the fingers.
                            NewsHint(model: practice).background(.stage).allowsHitTesting(false)
                        }
                    steps(for: model)
                }
            }
        }
        .task(id: app.isLibraryOpen) {
            // A page behind the notes must not change how the song plays.
            guard app.isLibraryOpen, model == nil else {
                return
            }
            let new: MatchModel = .init(practice)
            new.open()
            model = new
            await app.listen(to: song.id, for: new)
        }
    }

    /// The buttons that shift the notes by a bar, a beat or some milliseconds.
    private func steps(for model: MatchModel) -> some View {
        HStack(spacing: 0) {
            ForEach(ShiftStep.allCases, id: \.self) { step in
                HStack(spacing: 0) {
                    Button("\(step.name) earlier", systemImage: "chevron.left") {
                        model.shift(by: step.shift(-1))
                    }
                    Text(step.name)
                        .font(.system(size: Theme.TextSize.body))
                        .fixedSize()
                        .frame(maxWidth: .infinity)
                        .accessibilityHidden(true)
                    Button("\(step.name) later", systemImage: "chevron.right") {
                        model.shift(by: step.shift(1))
                    }
                }
            }
        }
        .buttonStyle(IconButtonStyle(size: Theme.TextSize.button, color: .ink))
        .buttonRepeatBehavior(.enabled)
        .padding(.top, Metrics.stepsSpace)
    }
}
