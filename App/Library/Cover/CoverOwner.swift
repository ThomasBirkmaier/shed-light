import Foundation
import PracticeCore

/// What the drummer can give a picture.
enum CoverOwner: Hashable {
    /// An album, whose picture holds for its songs, too.
    case album(Album.ID)

    /// A song.
    case song(LibrarySong.ID)
}

/// The pictures of the owners.
extension Library {
    /// Gives an album or a song a picture, or takes the present one away.
    mutating func setPicture(_ picture: UUID?, of owner: CoverOwner) {
        switch owner {
        case .album(let id):
            setPicture(picture, ofAlbum: id)

        case .song(let id):
            setPicture(picture, ofSong: id)
        }
    }

    /// Tells whether the drummer gave an album or a song a picture of its own.
    func hasPicture(_ owner: CoverOwner) -> Bool {
        switch owner {
        case .album(let id):
            album(id)?.picture != nil

        case .song(let id):
            song(id)?.picture != nil
        }
    }
}
