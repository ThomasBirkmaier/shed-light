import Foundation
import Notation
import PracticeCore

/// The settings that hold for the whole app.
struct AppSettings: Equatable {
    /// The settings of a new installation.
    static let standard: Self = .init()
    /// The smallest size of the notes with which a song opens.
    private static let leastOpeningZoom: Double = 0.4

    /// How the drummer practices.
    var practice: PracticeSettings = .standard
    /// The way in which the notes are drawn.
    var style: NotationStyle = .blocks
    /// How many times larger than usual the drummer wants the notes.
    var zoom: Double = 1
    /// Whether the app is light or dark.
    var brightness: Brightness = .automatic
    /// Tells whether the screen stays on its side, however the iPhone is held.
    var staysOnItsSide: Bool = false
    /// Tells whether the screen also stays on while no song plays, as long as the notes are open.
    var keepsScreenOn: Bool = false
    /// Tells whether the drummer has seen the gestures of the practice screen.
    var knowsGestures: Bool = false
    /// Tells whether the drummer has seen where the tempo and the levels live while the iPhone lies on its side.
    var knowsIsland: Bool = false
    /// How loud everything in the open song is, and what the click sounds like.
    var sound: SoundSettings = .init() {
        didSet {
            if let openSong: LibrarySong.ID, sound.songLevels != oldValue.songLevels {
                levels[openSong] = sound.songLevels
            }
        }
    }

    /// How loud each part is in the songs that the drummer has opened.
    var levels: [LibrarySong.ID: SongLevels] = [:]
    /// How much later than the system knows the sound of a device arrives, in seconds, by the identifier of the device.
    var delays: [String: TimeInterval] = [:]

    /// The song that the drummer practiced last, or nothing for the song that comes with the app.
    ///
    /// `open(_:)` changes it.
    var openSong: LibrarySong.ID?

    /// The album or the playlist from which the drummer opened that song, or nothing.
    var openList: OpenList?

    /// The size of the notes with which a song opens: the usual one if they were very small, as after a look at the
    /// whole song.
    var openingZoom: Double { zoom < Self.leastOpeningZoom ? 1 : zoom }

    /// Creates the settings of a new installation.
    private init() {
        // Every property has its standard value.
    }

    /// Remembers which song is open and brings back its levels.
    ///
    /// A song without levels of its own takes those of the song before, because the drummer mostly keeps the loudness
    /// of the click, and has them for itself from then on. Nothing in it is mute, so that no part seems to be missing.
    ///
    /// - Parameter song: The song, or nothing for the one that comes with the app.
    mutating func open(_ song: LibrarySong.ID?) {
        openSong = nil
        sound.songLevels = song.flatMap { song in levels[song] } ?? sound.songLevels.sounding
        openSong = song
        if let song: LibrarySong.ID {
            levels[song] = sound.songLevels
        }
    }

    /// Forgets a song that the drummer deletes.
    mutating func forget(_ song: LibrarySong.ID) {
        levels[song] = nil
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
