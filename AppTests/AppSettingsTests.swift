import Foundation
import Notation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks which settings hold for the whole app and that the app keeps them.
@Suite("Settings")
struct AppSettingsTests {
    /// The files of the test.
    private let folder: WorkFolder

    /// Prepares a new installation.
    init() throws {
        folder = try WorkFolder()
    }

    @Test("[SR-249909/AK-xdpy] draws blocks until the drummer chooses another style")
    func startsWithBlocks() {
        #expect(AppSettings.standard.style == .blocks)
    }

    @Test("[SR-249909/AK-p7kr] keeps the chosen style")
    func keepsStyle() throws {
        var settings: AppSettings = .standard
        settings.style = .handPath
        try FileStore(folder: folder.url).save(settings: settings)

        #expect(try FileStore(folder: folder.url).settings()?.style == .handPath)
    }

    @Test("keeps every setting for the next start")
    func keepsEverySetting() throws {
        var settings: AppSettings = .standard
        settings.open(UUID())
        settings.openList = .playlist(UUID())
        settings.practice.countInBars = 2
        settings.style = .handPath
        settings.zoom = 0.5
        settings.brightness = .dark
        settings.staysOnItsSide = true
        settings.keepsScreenOn = true
        settings.knowsGestures = true
        settings.knowsIsland = true
        settings.sound.click = SoundLevel(value: 0.4)
        settings.delays = ["Headphones": 0.2]
        // A new setting has to stand here and among the stored ones.
        for (usual, own): (Mirror.Child, Mirror.Child) in zip(
            Mirror(reflecting: AppSettings.standard).children,
            Mirror(reflecting: settings).children
        ) {
            #expect(String(describing: usual.value) != String(describing: own.value), "\(own.label ?? "")")
        }

        try FileStore(folder: folder.url).save(settings: settings)

        #expect(try FileStore(folder: folder.url).settings() == settings)
    }

    @Test("[SR-85dd82/AK-r6fg] plays the recording as loud as its file after an update and keeps the click")
    func playsFullBand() throws {
        let old: String = #"{"band":0.55,"drums":0.8,"click":0.4}"#

        let settings: SoundSettings = try JSONDecoder().decode(SoundSettings.self, from: Data(old.utf8))

        #expect(
            settings
                == SoundSettings(
                    band: SoundLevel(value: 1),
                    drums: SoundLevel(value: 1),
                    click: SoundLevel(value: 0.4)
                )
        )
        #expect(AppSettings.standard.sound.band == SoundLevel(value: 1))
    }

    @Test("[SR-85dd82/AK-r4dk] keeps the loudness that the drummer sets")
    func keepsLoudness() throws {
        var settings: AppSettings = .standard
        settings.sound = SoundSettings(
            band: SoundLevel(value: 0.3),
            drums: SoundLevel(value: 0.6),
            click: SoundLevel(value: 0.2)
        )
        try FileStore(folder: folder.url).save(settings: settings)

        #expect(try FileStore(folder: folder.url).settings()?.sound == settings.sound)
    }

    @Test(
        "[SR-11ca00/AK-b0ws] is light or dark like the iPhone until the drummer decides, and keeps the decision"
    )
    func keepsBrightness() throws {
        #expect(AppSettings.standard.brightness == .automatic)

        var settings: AppSettings = .standard
        settings.brightness = .light
        try FileStore(folder: folder.url).save(settings: settings)

        #expect(try FileStore(folder: folder.url).settings()?.brightness == .light)
    }

    @Test("[SR-3247d4/AK-d2n1] lets the screen turn off in a pause until the drummer decides otherwise")
    func keepsScreenChoice() throws {
        #expect(!AppSettings.standard.keepsScreenOn)

        var settings: AppSettings = .standard
        settings.keepsScreenOn = true
        try FileStore(folder: folder.url).save(settings: settings)

        #expect(try FileStore(folder: folder.url).settings()?.keepsScreenOn == true)
    }

    @Test("[SR-d42de5/AK-m1x7] keeps the size of the notes")
    func keepsZoom() throws {
        #expect(AppSettings.standard.zoom == 1)

        var settings: AppSettings = .standard
        settings.zoom = 0.4
        try FileStore(folder: folder.url).save(settings: settings)

        #expect(try FileStore(folder: folder.url).settings()?.zoom == 0.4)
    }

    @Test("[SR-5482cf/AK-g3wt] brings back the levels of each song, also after a new start")
    func keepsLevelsOfSong() throws {
        let mute: SongLevels = .init(
            band: SoundLevel(value: 0.8, isMuted: true),
            drums: SoundLevel(value: 0.6),
            click: SoundLevel(value: 0.4)
        )
        let first: LibrarySong.ID = UUID()
        let second: LibrarySong.ID = UUID()
        var settings: AppSettings = .standard
        settings.open(first)
        settings.sound.songLevels = mute
        settings.open(second)
        settings.sound.click = SoundLevel(value: 1)

        settings.open(first)
        #expect(settings.sound.songLevels == mute)
        settings.open(second)
        try FileStore(folder: folder.url).save(settings: settings)
        var stored: AppSettings = try #require(try FileStore(folder: folder.url).settings())

        #expect(stored.openSong == second)
        stored.open(first)
        #expect(stored.sound.songLevels == mute)
        stored.open(second)
        #expect(stored.sound.click.value == 1)
    }

    @Test("[SR-5482cf/AK-vhz5] keeps the levels of a song that the drummer never changed")
    func keepsUnchangedLevels() {
        let song: LibrarySong.ID = UUID()
        var settings: AppSettings = .standard
        settings.open(song)
        let levels: SongLevels = settings.sound.songLevels
        settings.open(UUID())
        settings.sound.band = SoundLevel(value: 0.3)

        settings.open(song)

        #expect(settings.sound.songLevels == levels)
    }

    @Test("[SR-5482cf/AK-p8nc] starts a new song with the levels of the one before, but with nothing mute")
    func startsWithLastLevels() {
        var settings: AppSettings = .standard
        settings.open(UUID())
        settings.sound.band.isMuted = true
        settings.sound.click = SoundLevel(value: 0.4)
        settings.sound.firstBeat = .otherBeats

        settings.open(UUID())

        #expect(settings.sound.band == SoundLevel(value: 1))
        #expect(settings.sound.click == SoundLevel(value: 0.4))
        #expect(settings.sound.firstBeat == .otherBeats)
    }
}
