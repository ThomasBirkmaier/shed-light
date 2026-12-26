import Foundation
import Notation
import PracticeCore

/// The settings that hold for the whole app.
struct AppSettings: Equatable {
    /// The settings of a new installation.
    static let standard: Self = .init()

    /// How the drummer practices.
    var practice: PracticeSettings = .standard
    /// The way in which the notes are drawn.
    var style: NotationStyle = .blocks
    /// How many times larger than usual the drummer wants the notes of a whole song.
    var zoom: Double = 1
    /// Whether the app is light or dark.
    var brightness: Brightness = .automatic
    /// Tells whether the screen stays on its side, however the iPhone is held.
    var staysOnItsSide: Bool = false
    /// Tells whether the drummer has seen where the tempo and the levels live while the iPhone lies on its side.
    var knowsIsland: Bool = false
    /// How loud everything is and what the click sounds like.
    var sound: SoundSettings = .init()
    /// How much later than the system knows the sound of a device arrives, in seconds, by the identifier of the device.
    var delays: [String: TimeInterval] = [:]

    /// The song that the drummer practiced last, or nothing for the song that comes with the app.
    var openSong: LibrarySong.ID?

    /// Creates the settings of a new installation.
    private init() {
        // Every property has its standard value.
    }

    /// Returns how much later than the system knows the sound of a device arrives, in seconds.
    func extraDelay(of device: OutputDevice) -> TimeInterval {
        delays[device.identifier] ?? 0
    }

    /// Tells whether a device sends the sound through the air and nobody measured yet how late it arrives.
    func isUnmatched(_ device: OutputDevice) -> Bool {
        device.isWireless && delays[device.identifier] == nil
    }
}
