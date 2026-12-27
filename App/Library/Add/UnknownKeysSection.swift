import SwiftUI

/// Asks which drums the keys play that the drum map does not know.
struct UnknownKeysSection: View {
    /// The songs that wait.
    let tray: ImportTray

    var body: some View {
        VStack(spacing: 0) {
            GroupHeading(title: "Which drums are these MIDI notes?")
            ForEach(tray.unknownKeys.keys.sorted(), id: \.self) { key in
                KeyRow(
                    key: key,
                    strokeCount: tray.unknownKeys[key],
                    instrument: tray.instrument(forKey: key)
                ) { instrument in
                    Task { await tray.assign(instrument, toKey: key) }
                }
            }
        }
    }
}
