import PracticeCore
import SwiftUI
import UniformTypeIdentifiers

/// Shows which drum each key plays, for all songs or for one of them.
struct DrumMapScreen: View {
    /// The measures of the list in points.
    private enum Metrics {
        /// The least width of a column with a number and its drum, and with the number of strokes too.
        static let columnWidth: CGFloat = 160
        static let countedWidth: CGFloat = 200
        static let columnSpace: CGFloat = 28
    }

    /// The state of the app.
    let app: AppModel
    /// The song that the map is for, or nothing for all songs.
    let song: LibrarySong?

    /// The number of strokes on each key of the song.
    @State private var strokes: [UInt8: Int] = [:]
    /// The map of the song, or nothing if the map for all songs holds.
    @State private var ownMap: DrumMap?
    /// Tells whether the drummer chooses a file.
    @State private var isChoosing: Bool = false
    /// Tells whether the app asks before it deletes the map of the song.
    @State private var isAsking: Bool = false

    /// The map that the screen shows.
    private var map: DrumMap { ownMap ?? app.shelf?.library.drumMap ?? .generalMIDI }

    /// The keys that the screen shows, from the lowest to the highest one.
    private var keys: [UInt8] {
        song == nil ? map.instruments.keys.sorted() : strokes.keys.sorted()
    }

    /// As many columns as have room for what each row tells.
    private var columns: [GridItem] {
        let width: CGFloat = song == nil ? Metrics.columnWidth : Metrics.countedWidth
        return [GridItem(.adaptive(minimum: width), spacing: Metrics.columnSpace, alignment: .leading)]
    }

    var body: some View {
        PlainPage(title: "Drum map", subtitle: song?.title ?? "Shared by all songs") {
            if song != nil {
                source
            }
            SettingRow(name: "Addictive Drums 2 map", info: nil) {
                Button("Import") { isChoosing = true }
                    .buttonStyle(PillButtonStyle(isFilled: false))
            }
            GroupHeading(title: "MIDI notes")
            LazyVGrid(columns: columns, spacing: 0) {
                ForEach(keys, id: \.self) { key in
                    KeyRow(key: key, strokeCount: strokes[key], instrument: map.instruments[key]) { drum in
                        setDrum(drum, toKey: key)
                    }
                }
            }
        }
        .task {
            if let song: LibrarySong {
                ownMap = app.drumMap(of: song.id)
                strokes = await app.strokes(of: song.id)
            }
        }
        .fileImporter(isPresented: $isChoosing, allowedContentTypes: UTType.drumMaps) { result in
            if case .success(let file) = result {
                Task {
                    if let read: DrumMap = await app.readDrumMap(file) {
                        change(to: read)
                    }
                }
            }
        }
    }

    /// Whether the song uses the map for all songs or one of its own.
    private var source: some View {
        SettingRow(
            name: "This song uses",
            info: """
                All songs use the shared map, so a change in it changes them all. “Own map” starts as a copy, \
                and its changes hold only for this song.
                """
        ) {
            ChoiceControl(
                choices: [
                    Choice(title: "Shared map", value: false), Choice(title: "Own map", value: true)
                ],
                chosen: ownMap != nil
            ) { isOwn in
                if isOwn, ownMap == nil {
                    setOwnMap(map)
                } else if !isOwn, ownMap != nil {
                    isAsking = true
                }
            }
        }
        .confirmationDialog(
            "This deletes the drum map of this song.",
            isPresented: $isAsking,
            titleVisibility: .visible
        ) {
            Button("Use the shared map", role: .destructive) { setOwnMap(nil) }
        }
    }

    /// Gives the song a map of its own, or lets it use the one for all songs again.
    private func setOwnMap(_ map: DrumMap?) {
        ownMap = map
        if let song: LibrarySong {
            Task { await app.setDrumMap(map, of: song.id) }
        }
    }

    /// Gives a key another drum in the map that holds now.
    ///
    /// Since the screen opened, another version of the map can have come from the folder of the app.
    private func setDrum(_ drum: DrumInstrument?, toKey key: UInt8) {
        guard let song: LibrarySong, let current: DrumMap = app.drumMap(of: song.id) else {
            ownMap = nil
            Task { await app.setDrumMap(map.assigning(drum, toKey: key)) }
            return
        }
        ownMap = current.assigning(drum, toKey: key)
        Task { await app.setDrum(drum, toKey: key, of: song.id) }
    }

    /// Replaces the map that the screen shows.
    private func change(to map: DrumMap) {
        if ownMap == nil {
            Task { await app.setDrumMap(map) }
        } else {
            setOwnMap(map)
        }
    }
}
