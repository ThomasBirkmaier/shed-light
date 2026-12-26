import PracticeCore
import SwiftUI

/// The list of the fills and the drummer's own loops.
struct PlacesMenu: View {
    /// The height of a row in points.
    static let rowHeight: CGFloat = 52

    /// What the drummer practices.
    let model: PracticeModel
    /// Closes the menu.
    let close: () -> Void

    /// The song.
    private var song: Song { model.session.song }

    var body: some View {
        LazyVStack(alignment: .leading, spacing: 0) {
            ForEach(song.spots) { spot in
                PlaceRow(
                    title: wording.name(of: spot),
                    place: wording.fullPlace(of: spot),
                    best: model.session.record.best(for: spot),
                    isChosen: isChosen(spot)
                ) {
                    PlacePicture(picture: model.picture, bars: song.practiceBarIndices(of: spot.range))
                } choose: {
                    model.send(.selectSpot(spot.id))
                    close()
                } remove: {
                    model.send(.removeSpot(spot.id))
                }
                Divider()
            }
            if song.spots.isEmpty {
                Text("No fills found. Mark some bars in the overview to make a loop.")
                    .font(.system(size: Theme.TextSize.setting))
            }
            if !model.session.song.edits.removedSpots.isEmpty {
                WordButton(title: "Bring back removed fills", isActive: true) { model.send(.restoreSpots) }
            }
            MenuNote(
                text: """
                    The app suggests the fills from the MIDI file. The number shows the highest tempo \
                    at which you had it.
                    """
            )
        }
    }

    /// The words for the state of practicing.
    private var wording: PracticeWording { PracticeWording(session: model.session) }

    /// Tells whether the drummer practices a place.
    private func isChosen(_ spot: Spot) -> Bool {
        spot.id == model.session.spot?.id && (model.session.stage == .fill || model.session.stage == .riff)
    }
}
