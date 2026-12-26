import Foundation
import Testing

@testable import PracticeCore

/// Checks that the app reads back what it stored, and refuses what it cannot use.
@Suite
struct StorageTests {
    private static let song: Song = Sketch.threeSections.song

    /// Writes a value and reads it again.
    private static func reread<Value: Codable>(_ value: Value) throws -> Value {
        try JSONDecoder().decode(Value.self, from: JSONEncoder().encode(value))
    }

    /// Reads a value from a text.
    private static func read<Value: Decodable>(_ type: Value.Type, _ text: String) throws -> Value {
        try JSONDecoder().decode(type, from: Data(text.utf8))
    }

    /// Returns a stored library with these parts.
    private static func libraryText(songs: [LibrarySong], albums: [Album], gigs: [Gig]) throws -> String {
        let parts: [(String, any Encodable)] = [
            ("songs", songs), ("albums", albums), ("gigs", gigs), ("drumMap", DrumMap.generalMIDI),
            ("version", Library.version)
        ]
        let members = try parts.map { name, value in
            let text = String(data: try JSONEncoder().encode(value), encoding: .utf8)
            return #""\#(name)":\#(text ?? "")"#
        }
        return "{" + members.joined(separator: ",") + "}"
    }

    @Test("[SR-223073/AK-gqvz] reads back the changes and the tempo of a song")
    func record() throws {
        var session = PracticeSession.new(Self.song)
        session.perform(
            .setTempo(beatsPerMinute: 90),
            .toggleTempo,
            .addSectionStart(Self.song.practiceBars[4].range.lowerBound, name: "Quiet"),
            .removeSectionStart(3),
            .removeSpot(Self.song.spots[0].id)
        )
        session.record.audioOffset = 0.112
        session.record.drumMap = DrumMap.generalMIDI.assigning(.china, toKey: 60)

        #expect(try Self.reread(session.record) == session.record)
        #expect(session.record != .new)
        #expect(try Self.reread(SongRecord.new) == .new)
        #expect(try Self.reread(session.after(.toggleTempo).record).tempoRatio == 0.75)
    }

    @Test("[SR-223073/AK-gn80] reads the record of a song that had loops and a tempo for each place")
    func oldRecord() throws {
        let removed = Self.song.spots[0].id
        let stored = """
            {
                "version": 1, "audioOffset": 0.5,
                "progress": [{"fill": {"spot": {"kind": "fill", "start": 7}}}, {"tempo": 80, "best": 75}],
                "edits": {
                    "loops": [[0, 61440]], "addedMarkers": [], "removedMarkers": [],
                    "removedSpots": [
                        {"kind": "fill", "start": \(removed.start.ticks)},
                        {"kind": "transition", "start": \(Self.song.spots[1].id.start.ticks)}
                    ]
                }
            }
            """
        let record = try Self.read(SongRecord.self, stored)
        let session = PracticeSession(song: Self.song, record: record, settings: .standard)

        #expect(record.audioOffset == 0.5)
        #expect(record.tempoRatio == 1)
        #expect(record.edits.removedSpots == [removed])
        #expect(session.song.spots.map(\.id) == [Self.song.spots[1].id])
    }

    @Test("[SR-223073/AK-sjjx] reads back the settings")
    func settings() throws {
        let settings = PracticeSettings.changed { settings in
            settings.leadBars = 0
            settings.tailBars = 3
            settings.countInBars = 2
            settings.repetition = .list
            settings.skipsRests = false
            settings.notation = .structure
            settings.announcement = .lastBars(2)
        }

        #expect(try Self.reread(settings) == settings)
    }

    @Test("[SR-223073/AK-txr0] reads back the library")
    func library() throws {
        var library = Library.empty
        let summary = SongSummary(of: Self.song)
        let album = library.album(named: "First")
        let new = library.importSong(fileName: "Song", summary: summary, into: album)
        let gig = library.addGig(named: "Spring")
        library.setSongs([new], of: gig)
        library.drumMap = DrumMap.generalMIDI.assigning(nil, toKey: 36)

        #expect(try Self.reread(library) == library)
    }

    @Test("[SR-223073/AK-r6nh] gives a setting that is not stored its standard value")
    func missingSetting() throws {
        let settings = try Self.read(PracticeSettings.self, #"{"leadBars": 0}"#)

        #expect(settings == .changed { settings in settings.leadBars = 0 })
    }

    @Test("[SR-223073/AK-gksv] reads whether each song repeats", arguments: [true, false])
    func oldSettings(repeatsSong: Bool) throws {
        let settings = try Self.read(PracticeSettings.self, #"{"repeatsSong": \#(repeatsSong)}"#)

        #expect(settings == .changed { settings in settings.repetition = repeatsSong ? .song : .off })
    }

    @Test("[SR-34f17a/AK-qrbz] writes its version and refuses data of a newer one")
    func newerVersion() throws {
        let stored = [try JSONEncoder().encode(SongRecord.new), try JSONEncoder().encode(Library.empty)]
            .compactMap { data in String(data: data, encoding: .utf8) }

        #expect(stored.count { text in text.contains(#""version":2"#) } == 2)
        #expect(throws: StoredDataError.newerVersion(3)) {
            try Self.read(SongRecord.self, #"{"version": 3}"#)
        }
        #expect(throws: StoredDataError.newerVersion(9)) {
            try Self.read(Library.self, #"{"version": 9}"#)
        }
    }

    @Test("[SR-34f17a/AK-t63z] refuses a tempo that the app cannot play", arguments: [0, 0.29, 1.21, -1])
    func damagedTempo(ratio: Double) throws {
        let new = try #require(String(data: JSONEncoder().encode(SongRecord.new), encoding: .utf8))
        for key in ["tempoRatio", "otherTempoRatio"] {
            let damaged = new.replacing(#""tempoRatio":1"#, with: #""\#(key)":\#(ratio)"#)

            #expect(damaged != new)
            #expect(throws: DecodingError.self) { try Self.read(SongRecord.self, damaged) }
        }
    }

    @Test("[SR-34f17a/AK-f6zq] refuses a library that names a song it does not hold")
    func missingSong() throws {
        var library = Library.empty
        let summary = SongSummary(of: Self.song)
        _ = library.importSong(fileName: "Song", summary: summary, into: library.album(named: "First"))
        let stored = try #require(String(data: JSONEncoder().encode(library), encoding: .utf8))
        let id = try #require(library.songs.first?.id.uuidString)
        let range = try #require(stored.range(of: #""songs":["\#(id)"]"#))
        let damaged = stored.replacingCharacters(in: range, with: #""songs":["\#(UUID().uuidString)"]"#)

        #expect(throws: DecodingError.self) { try Self.read(Library.self, damaged) }
    }

    @Test("[SR-34f17a/AK-tq3n] refuses a library with the same song or part twice")
    func doubles() throws {
        let summary = SongSummary(of: Self.song)
        let new = LibrarySong(id: UUID(), fileName: "Song", title: "Song", summary: summary)
        let album = Album(id: UUID(), name: "First", songs: [new.id])
        let other = Album(id: UUID(), name: "Second", songs: [new.id])
        let gig = Gig(id: UUID(), name: "Spring", songs: [new.id])
        let twice = Gig(id: UUID(), name: "Summer", songs: [new.id, new.id])
        let damaged = [
            try Self.libraryText(songs: [new, new], albums: [album], gigs: [gig]),
            try Self.libraryText(songs: [new], albums: [album, album], gigs: [gig]),
            try Self.libraryText(songs: [new], albums: [album, other], gigs: [gig]),
            try Self.libraryText(songs: [new], albums: [album], gigs: [gig, gig]),
            try Self.libraryText(songs: [new], albums: [album], gigs: [twice])
        ]
        let sound = try Self.libraryText(songs: [new], albums: [album], gigs: [gig])

        #expect(try Self.read(Library.self, sound).songs == [new])
        for text in damaged {
            #expect(throws: DecodingError.self) { try Self.read(Library.self, text) }
        }
    }
}
