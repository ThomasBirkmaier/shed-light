import PracticeCore
import SwiftUI
import UniformTypeIdentifiers

/// Shows which drum each key plays, for all songs or for one of them.
struct DrumMapScreen: View {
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

    /// The map that the screen shows.
    private var map: DrumMap { ownMap ?? app.shelf?.library.drumMap ?? .generalMIDI }

    /// The keys that the screen shows, from the lowest to the highest one.
    private var keys: [UInt8] {
        song == nil ? map.instruments.keys.sorted() : strokes.keys.sorted()
    }

    /// Tells whether the song has a map of its own, which starts as a copy of the map for all songs.
    private var hasOwnMap: Binding<Bool> {
        Binding {
            ownMap != nil
        } set: { isOwn in
            setOwnMap(isOwn ? map : nil)
        }
    }

    var body: some View {
        List {
            Section {
                if song != nil {
                    Toggle("Give this song its own drum map", isOn: hasOwnMap)
                        .tint(.mutedInk)
                }
                Button("Import an Addictive Drums 2 map", systemImage: "folder") { isChoosing = true }
                    .frame(minHeight: Theme.touchSize)
            } footer: {
                Text(ownMap == nil ? "Changes apply to all songs." : "Changes apply only to this song.")
            }
            .listRowBackground(Color.panel)
            Section("MIDI notes") {
                ForEach(keys, id: \.self) { key in
                    KeyRow(key: key, strokeCount: strokes[key], instrument: map.instruments[key]) { drum in
                        change(to: map.assigning(drum, toKey: key))
                    }
                }
            }
            .listRowBackground(Color.panel)
        }
        .scrollContentBackground(.hidden)
        .background(.stage)
        .navigationTitle(song?.title ?? "Drum map")
        .navigationBarTitleDisplayMode(.inline)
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

    /// Gives the song a map of its own, or lets it use the one for all songs again.
    private func setOwnMap(_ map: DrumMap?) {
        ownMap = map
        if let song: LibrarySong {
            Task { await app.setDrumMap(map, of: song.id) }
        }
    }

    /// Changes the map that the screen shows.
    private func change(to map: DrumMap) {
        if ownMap == nil {
            Task { await app.setDrumMap(map) }
        } else {
            setOwnMap(map)
        }
    }
}
