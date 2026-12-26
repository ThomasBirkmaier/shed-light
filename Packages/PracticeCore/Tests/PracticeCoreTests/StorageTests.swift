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
            ("version", 1)
        ]
        let members = try parts.map { name, value in
            let text = String(data: try JSONEncoder().encode(value), encoding: .utf8)
            return #""\#(name)":\#(text ?? "")"#
        }
        return "{" + members.joined(separator: ",") + "}"
    }

    @Test("[SR-223073/AK-gqvz] reads back the changes and the progress of a song")
    func record() throws {
        var session = PracticeSession.new(Self.song)
        session.perform(
            .addLoop(.zero..<Position(ticks: 1)),
            .setTempo(80),
            .confirm,
            .addSectionStart(Self.song.practiceBars[4].range.lowerBound, name: "Quiet"),
            .removeSectionStart(3),
            .removeSpot(Self.song.spots[0].id),
            .setStage(.section),
            .setStage(.song)
        )
        session.record.audioOffset = 0.112
        session.record.drumMap = DrumMap.generalMIDI.assigning(.china, toKey: 60)

        #expect(try Self.reread(session.record) == session.record)
        #expect(session.record != .new)
        #expect(try Self.reread(SongRecord.new) == .new)
    }

    @Test("[SR-223073/AK-sjjx] reads back the settings")
    func settings() throws {
        let settings = PracticeSettings.changed { settings in
            settings.leadBars = 0
            settings.tailBars = 3
            settings.countIn = .never
            settings.automation = .next
            settings.repeatsSong = true
            settings.skipsRests = false
            settings.drums = .alternating
            settings.notation = .structure
            settings.announcement = .lastBars(2)
        }

        #expect(try Self.reread(settings) == settings)
    }

    @Test("[SR-223073/AK-txr0] reads back the library")
    func library() throws {
        var library = Library.empty
        let summary = SongSummary(of: Self.song, record: .new)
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

    @Test("[SR-34f17a/AK-qrbz] writes its version and refuses data of a newer one")
    func newerVersion() throws {
        let stored = [try JSONEncoder().encode(SongRecord.new), try JSONEncoder().encode(Library.empty)]
            .compactMap { data in String(data: data, encoding: .utf8) }

        #expect(stored.count { text in text.contains(#""version":1"#) } == 2)
        #expect(throws: StoredDataError.newerVersion(2)) {
            try Self.read(SongRecord.self, #"{"version": 2}"#)
        }
        #expect(throws: StoredDataError.newerVersion(9)) {
            try Self.read(Library.self, #"{"version": 9}"#)
        }
    }

    @Test("[SR-34f17a/AK-t63z] refuses a tempo that the app cannot play", arguments: [0, 29, 121, -5])
    func damagedTempo(tempo: Int) {
        #expect(throws: DecodingError.self) {
            try Self.read(TargetProgress.self, #"{"tempo": \#(tempo)}"#)
        }
        #expect(throws: DecodingError.self) {
            try Self.read(TargetProgress.self, #"{"best": \#(tempo)}"#)
        }
    }

    @Test("[SR-34f17a/AK-f6zq] refuses a library that names a song it does not hold")
    func missingSong() throws {
        var library = Library.empty
        let summary = SongSummary(of: Self.song, record: .new)
        _ = library.importSong(fileName: "Song", summary: summary, into: library.album(named: "First"))
        let stored = try #require(String(data: JSONEncoder().encode(library), encoding: .utf8))
        let id = try #require(library.songs.first?.id.uuidString)
        let range = try #require(stored.range(of: #""songs":["\#(id)"]"#))
        let damaged = stored.replacingCharacters(in: range, with: #""songs":["\#(UUID().uuidString)"]"#)

        #expect(throws: DecodingError.self) { try Self.read(Library.self, damaged) }
    }

    @Test("[SR-34f17a/AK-tq3n] refuses a library with the same song or part twice")
    func doubles() throws {
        let summary = SongSummary(of: Self.song, record: .new)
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
