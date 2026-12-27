import Foundation

/// The pictures that the drummer gives to albums and songs.
extension AppModel {
    /// Gives an album or a song a picture, or tells why that did not work.
    ///
    /// The picture can take a while if it comes from iCloud. What the drummer decides in the meantime counts more.
    ///
    /// - Parameters:
    ///   - owner: The album or the song.
    ///   - read: Reads the picture, or returns nothing if the drummer chose something else.
    func choosePicture(for owner: CoverOwner, _ read: () async throws -> CoverPicture?) async {
        let choice: UUID = .init()
        pictureChoices[owner] = choice
        var picture: CoverPicture?
        var failure: any Error = LibraryError.unreadablePicture
        do {
            picture = try await read()
        } catch {
            failure = error
        }
        guard pictureChoices[owner] == choice else {
            return
        }
        pictureChoices[owner] = nil
        if let picture: CoverPicture {
            setPicture(picture, of: owner)
        } else {
            problem = Problem(title: "The picture could not be read", error: failure)
        }
    }

    /// Takes the picture of the drummer away from an album or a song, or tells why that did not work.
    func removePicture(of owner: CoverOwner) {
        pictureChoices[owner] = nil
        setPicture(nil, of: owner)
    }

    /// Keeps a picture or takes it away, or tells why that did not work.
    private func setPicture(_ picture: CoverPicture?, of owner: CoverOwner) {
        do {
            if let name: UUID = try shelf?.setPicture(picture?.file, of: owner), let picture: CoverPicture {
                // The cover would otherwise go back to an older one until the app has read the new file.
                covers.show(picture, as: name)
            }
        } catch {
            problem = Problem(title: "The picture could not be saved", error: error)
        }
    }
}
