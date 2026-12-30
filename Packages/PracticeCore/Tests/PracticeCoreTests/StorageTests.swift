import Foundation
import Testing

@testable import PracticeCore

/// Checks that the app reads back what it stored, and refuses what it cannot use.
@Suite
struct StorageTests {
    private static let song: Song = Sketch.threeSections.song

    /// Writes a value and reads it again.
    static func reread<Value: Codable>(_ value: Value) throws -> Value {
        try JSONDecoder().decode(Value.self, from: JSONEncoder().encode(value))
    }

    /// Reads a value from a text.
    static func read<Value: Decodable>(_ type: Value.Type, _ text: String) throws -> Value {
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
            .after(.loopBars(6..<9), .selectSection(1))
        session.perform(
            .setTempo(beatsPerMinute: 90),
            .toggleTempo,
            .addSectionStart(Self.song.practiceBars[4].range.lowerBound, name: "Quiet"),
            .removeSectionStart(3)
        )
        session.record.placement = SongPlacement(
            leadIn: 61_440,
            audioOffset: 0.112,
            start: 2.112,
            source: .byHand,
            measuredStart: 2.1
        )
        session.record.drumMap = DrumMap.generalMIDI.assigning(.china, toKey: 60)
        session.record.folderDrumMap = DrumMap.generalMIDI

        #expect(try Self.reread(session.record) == session.record)
        #expect(session.record != .new)
        #expect(try Self.reread(SongRecord.new) == .new)
        #expect(try Self.reread(session.after(.toggleTempo).record).tempoRatio == 0.75)
    }

    @Test("[SR-ce4c4b/AK-sxxx] remembers that the drummer set the place of the strokes")
    func placeByHand() throws {
        let session = PracticeSession.new(Self.song).after(.moveStrokes(.beats(5)))
        let record = try Self.reread(session.record)
        let opened = PracticeSession(song: Self.song, record: record, settings: .standard)

        #expect(record == session.record)
        #expect(record.placement.source == .byHand)
        #expect(opened.song.firstStrokeBar == 2)
        #expect(opened.song == session.song)
    }

    @Test("[SR-7c8cb8/AK-qbt5] reads back the gains of a song")
    func gains() throws {
        var record = PracticeSession.new(Self.song).after(.setGain(decibels: 2.5)).record
        record.suggestGain(-6)
        let unmatched = PracticeSettings.changed { settings in settings.matchesLoudness = false }
        let edits = #""edits": {"addedMarkers": [], "removedMarkers": [], "removedSpots": []}"#
        let old = try Self.read(SongRecord.self, #"{"version": 2, "audioOffset": 0, \#(edits)}"#)

        #expect(try Self.reread(record) == record)
        #expect(record.suggestedGain == -6)
        #expect(record.chosenGain == 2.5)
        #expect(try Self.reread(unmatched) == unmatched)
        #expect(try Self.read(PracticeSettings.self, #"{"leadBars": 1}"#).matchesLoudness)
        #expect(old.suggestedGain == nil)
        #expect(old.chosenGain == nil)
    }

    @Test("[SR-223073/AK-gn80] reads the record of a song that had loops and a tempo for each place")
    func oldRecord() throws {
        let start = Self.song.practiceBars[4].range.lowerBound
        let stored = """
            {
                "version": 1, "audioOffset": 0.5,
                "progress": [{"fill": {"spot": {"kind": "fill", "start": 7}}}, {"tempo": 80, "best": 75}],
                "edits": {
                    "loops": [[0, 61440]], "removedMarkers": [],
                    "addedMarkers": [{"position": \(start.ticks), "name": "Quiet"}],
                    "removedSpots": [{"kind": "fill", "start": \(Self.song.spots[0].range.lowerBound.ticks)}]
                }
            }
            """
        let record = try Self.read(SongRecord.self, stored)
        let session = PracticeSession(song: Self.song, record: record, settings: .standard)

        #expect(record.tempoRatio == 1)
        #expect(session.song.sections.map(\.name) == ["Verse", "Quiet", "Chorus", "Verse"])
        #expect(session.song.spots.map(\.id) == Self.song.spots.map(\.id))
    }

    @Test("[SR-223073/AK-cq40] reads the shift that an older version stored", arguments: [1, 2])
    func oldPlace(version: Int) throws {
        let edits = #""edits": {"addedMarkers": [], "removedMarkers": []}"#
        let record = try Self.read(
            SongRecord.self,
            #"{"version": \#(version), "audioOffset": 0.5, "tempoRatio": 1, \#(edits)}"#
        )

        #expect(record.placement == SongPlacement(leadIn: 0, audioOffset: 0.5, source: .unmeasured))
    }

    @Test("[SR-223073/AK-jhdf] opens a song of version 3 as a whole at its start")
    func recordWithoutLoops() throws {
        let stored = """
            {
                "version": 3, "tempoRatio": 0.75, "otherTempoRatio": 0.75,
                "placement": {
                    "leadIn": 184320, "audioOffset": 0.1, "start": 6.1, "source": "measured", "measuredStart": 6.1
                },
                "edits": {"addedMarkers": [], "removedMarkers": [], "removedSpots": []}
            }
            """
        let record = try Self.read(SongRecord.self, stored)
        let session = PracticeSession(song: Self.song, record: record, settings: .standard)

        #expect(session.song.firstStrokeBar == 3)
        #expect(session.stage == .song)
        #expect(session.marking == nil)
        #expect(session.position == .zero)
        #expect(session.tempoRatio == 0.75)
    }

    @Test("[SR-223073/AK-sjjx] reads back the settings")
    func settings() throws {
        let settings = PracticeSettings.changed { settings in
            settings.countInBars = 2
            settings.repetition = .list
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
        library.folderDrumMap = DrumMap.generalMIDI

        #expect(try Self.reread(library) == library)
    }

    @Test("[SR-223073/AK-txr0] reads a library without the length of the recordings")
    func oldSummary() throws {
        let summary = try Self.read(SongSummary.self, #"{"duration": 8, "fillCount": 1}"#)

        #expect(summary.duration == 8)
        #expect(summary.recordingDuration == nil)
    }

    @Test("[SR-223073/AK-r6nh] gives a setting that is not stored its standard value")
    func missingSetting() throws {
        let settings = try Self.read(PracticeSettings.self, #"{"leadBars": 3, "countInBars": 1}"#)

        #expect(settings == .changed { settings in settings.countInBars = 1 })
    }

    @Test("[SR-223073/AK-j8fh] skips only the setting that it cannot read, if the decoder asks for it")
    func unknownSetting() throws {
        let stored = #"{"notation": "ghosts", "repetition": "list", "countInBars": 1}"#
        let decoder = JSONDecoder()
        decoder.userInfo[try #require(PracticeSettings.skipsUnreadable)] = true

        #expect(throws: DecodingError.self) { try Self.read(PracticeSettings.self, stored) }
        let settings = try decoder.decode(PracticeSettings.self, from: Data(stored.utf8))
        #expect(
            settings
                == .changed { settings in
                    settings.countInBars = 1
                    settings.repetition = .list
                }
        )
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

        #expect(stored.count { text in text.contains(#""version":4"#) } == 1)
        #expect(stored.count { text in text.contains(#""version":2"#) } == 1)
        #expect(throws: StoredDataError.newerVersion(5)) {
            try Self.read(SongRecord.self, #"{"version": 5}"#)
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

    @Test(
        "[SR-34f17a/AK-xfpj] refuses a place that no MIDI file can have",
        arguments: [
            SongPlacement(leadIn: -1, audioOffset: 0, source: .byHand),
            SongPlacement(leadIn: .max, audioOffset: 0, source: .byHand),
            SongPlacement(leadIn: 0, audioOffset: 86_401, source: .byHand),
            SongPlacement(leadIn: 0, audioOffset: -86_401, source: .byHand),
            SongPlacement(leadIn: 0, audioOffset: 0, start: 86_401, source: .byHand, measuredStart: 0),
            SongPlacement(leadIn: 0, audioOffset: 0, start: 0, source: .byHand, measuredStart: 86_401)
        ]
    )
    func damagedPlace(placement: SongPlacement) throws {
        var record = SongRecord.new
        record.placement = placement
        let stored = try JSONEncoder().encode(record)

        #expect(throws: DecodingError.self) { try JSONDecoder().decode(SongRecord.self, from: stored) }
    }

    @Test("[SR-34f17a/AK-xfpj] refuses an old shift that no recording can have")
    func damagedShift() {
        let edits = #""edits": {"addedMarkers": [], "removedMarkers": []}"#

        #expect(throws: DecodingError.self) {
            try Self.read(SongRecord.self, #"{"version": 2, "audioOffset": 90000, \#(edits)}"#)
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
