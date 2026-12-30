import Foundation
import Notation
import PracticeCore
import SongFolder
import Testing

@testable import ShedLight

/// Checks that the app finds everything that it stored before an update.
@Suite("Stored data")
struct StoredDataTests {
    /// The identity of the song.
    private static let song: String = "C48B7586-F30A-4E85-8BFB-C5994C7D2EE8"
    /// The identity of the playlist.
    private static let playlist: String = "2991DAD9-6B91-4B70-B77D-A13529E23FBB"

    /// The settings, which all differ from those of a new installation.
    private static let settings: String = """
        {
            "brightness": "Dark", "delays": {"Headphones": 0.18}, "keepsScreenOn": true,
            "knowsGestures": true, "knowsIsland": true,
            "levels": ["\(song)", {
                "band": {"isMuted": true, "value": 0.5}, "click": {"isMuted": false, "value": 0.25},
                "drums": {"isMuted": false, "value": 0.75}
            }],
            "openList": {"playlist": {"_0": "\(playlist)"}}, "openSong": "\(song)",
            "practice": {
                "announcement": {"lastBars": {"_0": 2}}, "countInBars": 1, "matchesLoudness": false,
                "notation": "fills", "repetition": "list"
            },
            "sound": {
                "click": 0.25, "drumRecording": 0.75, "recording": 0.5, "offbeats": "Always",
                "firstBeat": {"level": 0.5, "pitch": 1000, "timbre": "Bell"},
                "otherBeats": {"level": 0.25, "pitch": 500, "timbre": "Stick"}
            },
            "staysOnItsSide": true, "style": "Hand path", "zoom": 1.5
        }
        """

    /// The library with a song in an album and in a playlist.
    private static let library: String = """
        {
            "albums": [
                {"id": "3B8BFCAA-82D3-4CD2-BC6E-16C2B7F50616", "name": "Album", "songs": ["\(song)"]}
            ],
            "drumMap": {"instruments": [38, "snare"]},
            "gigs": [{"id": "\(playlist)", "name": "Playlist", "songs": ["\(song)"]}],
            "songs": [{
                "fileName": "Song", "id": "\(song)", "title": "My song",
                "summary": {"duration": 16, "fillCount": 2, "needsCheck": false, "recordingDuration": 16.5}
            }],
            "version": 2
        }
        """

    /// What the library took from the folder in iCloud Drive, and a file that the drummer gave to the song.
    private static let memory: String = """
        {
            "decisions": [{
                "album": "Album", "choices": {"drums": 1798558973},
                "files": {"drums": {
                    "isHere": true, "kind": "audio", "place": "Album/Bounce.wav",
                    "version": {"second": 1798558970, "size": 44}
                }},
                "name": "Bounce", "song": "\(song)", "spares": []
            }],
            "files": [{
                "entry": {
                    "isRefused": false, "isReplaced": false, "part": "score", "song": "\(song)",
                    "version": {"second": 1798558972, "size": 297}
                },
                "path": "Album/Song.mid"
            }],
            "version": 1
        }
        """

    /// The changes and the progress in the song.
    private static let record: String = """
        {
            "drumMap": {"instruments": [36, "kick"]},
            "edits": {"addedMarkers": [{"name": "Riff", "position": 245760}], "removedMarkers": []},
            "loops": {"isSectionLast": false, "marking": {"isOn": true, "range": [61440, 184320]}},
            "otherTempoRatio": 0.75,
            "placement": {
                "audioOffset": 0.125, "leadIn": 0, "measuredStart": 0.125, "source": "measured",
                "start": 0.125
            },
            "position": 61440, "tempoRatio": 0.75, "version": 4
        }
        """

    /// The names that the files of the song have outside of the app.
    private static let names: String = #"{"band": "Song.wav", "score": "Song.mid"}"#

    /// The files of the test.
    private let folder: WorkFolder
    /// Reads and writes the data.
    private let store: FileStore

    /// Prepares an app that has the data.
    init() throws {
        folder = try WorkFolder()
        store = FileStore(folder: folder.url)
        let texts: [String: String] = [
            "settings.json": Self.settings, "library.json": Self.library, "folder.json": Self.memory,
            "songs/\(Self.song)/record.json": Self.record, "songs/\(Self.song)/names.json": Self.names
        ]
        for (name, text): (String, String) in texts {
            try folder.write(Array(text.utf8), to: name)
        }
    }

    /// Returns the same values in one order, so that two texts with the same values are equal.
    private func sorted(_ text: String) throws -> Data {
        let values: Any = try JSONSerialization.jsonObject(with: Data(text.utf8))
        return try JSONSerialization.data(withJSONObject: values, options: .sortedKeys)
    }

    /// Returns the values in a file in this order.
    private func content(of name: String) throws -> Data {
        try sorted(try String(contentsOf: folder.url.appending(path: name), encoding: .utf8))
    }

    @Test("[SR-223073/AK-sjjx] reads and stores the settings without a change")
    func keepsSettings() throws {
        let read: AppSettings = try #require(try store.settings())
        try store.save(settings: read)

        #expect(try content(of: "settings.json") == sorted(Self.settings))
        #expect(read.style == .handPath)
        #expect(read.openSong?.uuidString == Self.song)
        #expect(read.levels.values.map(\.band) == [SoundLevel(value: 0.5, isMuted: true)])
        #expect(read.delays == ["Headphones": 0.18])
    }

    @Test("[SR-223073/AK-txr0] stores the library and the memory of the folder without a change")
    func keepsLibrary() throws {
        let read: Library = try #require(try store.library())
        try store.save(library: read)
        try store.save(folderMemory: try #require(try store.folderMemory()))

        #expect(try content(of: "library.json") == sorted(Self.library))
        #expect(try content(of: "folder.json") == sorted(Self.memory))
        #expect(read.songs.map(\.title) == ["My song"])
        #expect(read.albums.map(\.songs) == [read.songs.map(\.id)])
    }

    @Test("[SR-34f17a/AK-qrbz] says that a newer version of the app saved what it refuses")
    func refusesNewerVersion() throws {
        let id: LibrarySong.ID = try #require(UUID(uuidString: Self.song))
        for name: String in ["library.json", "songs/\(Self.song)/record.json"] {
            var values: [String: Any] = try #require(
                try JSONSerialization.jsonObject(with: try content(of: name)) as? [String: Any]
            )
            values["version"] = 99
            try folder.write([UInt8](try JSONSerialization.data(withJSONObject: values)), to: name)
        }

        let reasons: [(any Error)?] = [
            #expect(throws: (any Error).self) { try store.library() },
            #expect(throws: (any Error).self) { try store.record(of: id) }
        ]

        for reason: (any Error)? in reasons {
            let error: any Error = try #require(reason)
            let words: String = ErrorWords.text(for: error)
            #expect(words == "A newer version of ShedLight saved this. Please update the app.")
        }
    }

    @Test("[SR-223073/AK-gqvz] keeps the record and the names of a song when it gets a new recording")
    func keepsRecord() throws {
        let place: String = "songs/\(Self.song)"
        let id: LibrarySong.ID = try #require(UUID(uuidString: Self.song))
        for name: String in ["notes.mid", "band.wav"] {
            try folder.write([1], to: "\(place)/\(name)")
        }
        let read: SongRecord = try #require(try store.record(of: id))
        var files: SongFiles = try store.files(of: id)
        files = SongFiles(
            name: files.name,
            album: nil,
            midi: files.midi,
            audio: try folder.write([2], to: "New.mp3"),
            drums: nil
        )
        try store.take(files, with: read, for: id)

        #expect(try content(of: "\(place)/record.json") == sorted(Self.record))
        let kept: [SongPart: String] = try store.files(of: id).originalNames
        #expect(kept == [.band: "New.mp3", .score: "Song.mid"])
    }

    @Test("[SR-223073/AK-j8fh] [SR-223073/AK-kw8d] loses only the settings that it cannot read")
    func keepsOtherSettings() throws {
        let newer: String = Self.settings.replacing(#""Dark""#, with: #""Stage""#)
            .replacing(#""Always""#, with: #""Triplets""#)
            .replacing(#""fills""#, with: #""ghosts""#)
        var expected: AppSettings = try #require(try store.settings())
        expected.brightness = .automatic
        expected.sound.offbeats = .whenSlow
        expected.practice.notation = .everything
        for number: Int in 1...2 {
            try folder.write(Array(newer.utf8), to: "settings.json")
            let next: FileStore = .init(folder: folder.url)

            #expect(try next.settings() == expected)
            #expect(try content(of: "settings.json") == sorted(newer))
            try next.save(settings: expected)
            try next.save(settings: .standard)

            #expect(try content(of: "settings-unreadable-\(number).json") == sorted(newer))
            #expect(try FileStore(folder: folder.url).settings() == .standard)
        }
        let files: [String] = try FileManager.default.contentsOfDirectory(
            atPath: folder.url.path(percentEncoded: false)
        )
        #expect(files.count { name in name.hasPrefix("settings") } == 3)
    }

    @Test("[SR-223073/AK-kw8d] keeps settings that it cannot read at all")
    func keepsDamagedSettings() throws {
        try folder.write([1, 2, 3], to: "settings.json")

        #expect(throws: (any Error).self) { try store.settings() }
        try store.save(settings: .standard)

        let kept: URL = folder.url.appending(path: "settings-unreadable-1.json")
        #expect(try Data(contentsOf: kept) == Data([1, 2, 3]))
        #expect(try store.settings() == .standard)
    }
}
