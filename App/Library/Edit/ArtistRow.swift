import PracticeCore
import SwiftUI

/// Changes the artist of a song or an album.
struct ArtistRow: View {
    /// The songs, albums and playlists.
    let library: Library
    /// The present artist, or nothing.
    let artist: String?
    /// Tells whether there can be none; a song on an album has at least the artist of the album.
    let allowsNone: Bool
    /// Takes the new artist, or nothing for none.
    let choose: (String?) -> Void

    /// Tells whether the app asks for the name of a new artist.
    @State private var isNaming: Bool = false

    /// The artist in the list of all.
    private var chosen: Binding<String?> {
        Binding {
            library.knownArtist(artist)
        } set: { name in
            choose(name)
        }
    }

    var body: some View {
        MenuRow(name: "Artist", value: library.knownArtist(artist) ?? "None") {
            Picker("Artist", selection: chosen) {
                if allowsNone {
                    Text("None").tag(String?.none)
                }
                ForEach(library.artistsByName, id: \.self) { name in
                    Text(name).tag(String?.some(name))
                }
            }
            Button("New artist", systemImage: "plus") { isNaming = true }
        }
        .modifier(NameQuestion(title: "New artist", isAsking: $isNaming, add: choose))
    }
}
