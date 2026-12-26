import PracticeCore
import SwiftUI

/// Asks which drum a key of a MIDI file plays.
struct KeyRow: View {
    /// The number of the key.
    let key: UInt8
    /// The number of strokes on the key, or nothing if no song is meant.
    let strokeCount: Int?
    /// The drum of the key, or nothing if the app does not know it.
    let instrument: DrumInstrument?
    /// Takes the drum that the drummer chooses.
    let choose: (DrumInstrument?) -> Void

    /// The words for the key, such as `Note 60, 12 strokes`.
    private var title: String {
        "Note \(key)" + (strokeCount.map { count in ", " + count.counting("stroke") } ?? "")
    }

    var body: some View {
        Picker(
            title,
            selection: Binding {
                instrument
            } set: { chosen in
                choose(chosen)
            }
        ) {
            Text("Choose").tag(DrumInstrument?.none)
            ForEach(DrumInstrument.allCases, id: \.self) { instrument in
                Text(instrument.title).tag(DrumInstrument?.some(instrument))
            }
        }
        .frame(minHeight: Theme.touchSize)
    }
}
