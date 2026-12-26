import Testing

import struct Foundation.URL

@testable import SongFolder

/// Checks how the app tells the song from its drums by what it hears.
@Suite("Sound of recordings")
struct HeardRecordingsTests {
    /// What sounds in some recordings.
    private struct Sound {
        /// The recordings with the strokes of the MIDI file.
        let strokes: [String]
        /// The recordings in which other ones sound.
        let wholes: [String: [String]]
        /// The recordings in which the strokes sound at another moment.
        var late: [String] = []
        /// The seconds of the recordings that do not have the usual length.
        var lengths: [String: Double] = [:]
        /// The recordings that the app cannot read.
        var damaged: [String] = []
    }

    /// The usual seconds of a recording.
    private static let duration: Double = 200

    /// Returns a file that exists only by name: the MIDI file or a recording.
    private static func file(_ name: String) -> ImportFile {
        name.hasSuffix(".mid")
            ? ImportFile(url: URL(filePath: "/\(name)"), kind: .midi, album: nil)
            : ImportFile(url: URL(filePath: "/\(name).wav"), kind: .audio, album: nil)
    }

    /// Returns what the app hears in all of these recordings.
    private static func hear(_ sound: Sound, in names: [String], for score: String) -> HeardRecordings {
        let readable: [String] = names.filter { name in !sound.damaged.contains(name) }
        let facts: [URL: HeardRecordings.Fact] = .init(
            uniqueKeysWithValues: readable.map { name in
                let length: Double = sound.lengths[name] ?? duration
                let start: Double = sound.late.contains(name) ? 1 : 0
                let strokesStart: Double? = sound.strokes.contains(name) ? start : nil
                return (file(name).url, HeardRecordings.Fact(strokesStart: strokesStart, duration: length))
            }
        )
        let pairs: [HeardRecordings.Pair] = sound.wholes.flatMap { whole, parts in
            parts.map { part in HeardRecordings.Pair(whole: file(whole).url, part: file(part).url) }
        }
        return HeardRecordings(
            SoundQuestion(score: file(score).url, recordings: Set(names.map(file).map(\.url))),
            facts: facts,
            pairs: Set(pairs)
        )
    }

    /// Sorts recordings for a MIDI file after the app heard them, in every order.
    ///
    /// - Returns: The names for the song and for the drums, one entry for each different result.
    private static func pairs(
        _ names: [String],
        with sound: Sound,
        for score: String
    ) -> Set<[String?]> {
        let heard: HeardRecordings = hear(sound, in: names, for: score)
        let orders: [[String]] = names.indices.flatMap { index in
            let order: [String] = Array(names[index...] + names[..<index])
            return [order, order.reversed()]
        }
        return Set(
            orders.map { order in
                let pairing: ImportPairing = .init(
                    order.map(file) + [file(score)],
                    besides: [],
                    refused: [],
                    hearing: Hearing([heard])
                )
                #expect(pairing.hearing.questions.isEmpty)
                #expect(pairing.songs.count == 1)
                return [pairing.songs.first?.audio, pairing.songs.first?.drums].map { file in
                    file?.deletingPathExtension().lastPathComponent
                }
            }
        )
    }

    /// Sorts recordings whose names have nothing to do with that of the MIDI file.
    private static func pairs(_ names: [String], with sound: Sound) -> Set<[String?]> {
        pairs(names, with: sound, for: "Notes.mid")
    }

    @Test("[SR-175d1b/AK-r3sm] knows the drums that sound in the song, also if the names say something else")
    func knowsDrumsInSong() {
        let sound: Sound = .init(strokes: ["One", "Two"], wholes: ["Two": ["One"]])
        #expect(Self.pairs(["One", "Two"], with: sound) == [["Two", "One"]])

        let names: [String] = ["Song", "Song Drums"]
        let wrong: Sound = .init(strokes: names, wholes: ["Song Drums": ["Song"]])
        #expect(Self.pairs(names, with: wrong) == [["Song Drums", "Song"]])
    }

    @Test("[SR-175d1b/AK-k9ty] knows the drums and the song without them if the names say nothing")
    func knowsStrokes() {
        let sound: Sound = .init(strokes: ["One"], wholes: [:])
        #expect(Self.pairs(["One", "Two"], with: sound) == [["Two", "One"]])
        #expect(Self.pairs(["One", "Two"], with: sound, for: "Two.mid") == [["Two", "One"]])
    }

    @Test("[SR-175d1b/AK-sy0s] prefers the song without its drums to the one with them")
    func prefersBand() {
        let sound: Sound = .init(
            strokes: ["All", "Beat"],
            wholes: ["All": ["Beat", "Rest"], "Rest": ["All"]]
        )
        #expect(Self.pairs(["All", "Beat", "Rest"], with: sound) == [["Rest", "Beat"]])
        #expect(Self.pairs(["All", "Rest"], with: sound) == [["Rest", nil]])
        #expect(Self.pairs(["All", "Beat"], with: sound) == [["All", "Beat"]])
    }

    @Test("[SR-175d1b/AK-p4jb] goes by the names if the sound says nothing")
    func trustsNames() {
        let names: [String] = ["Song", "Song Drums"]
        for sound: Sound in [
            Sound(strokes: [], wholes: [:]), Sound(strokes: names, wholes: [:]),
            Sound(strokes: ["Song"], wholes: [:]),
            Sound(strokes: names, wholes: ["Song": ["Song Drums"], "Song Drums": ["Song"]]),
            Sound(strokes: [], wholes: ["Song": ["Song Drums"], "Song Drums": ["Song"]])
        ] {
            #expect(Self.pairs(names, with: sound) == [["Song", "Song Drums"]])
        }
    }

    @Test("[SR-175d1b/AK-p4jb] goes by the names if the strokes also sound in the song without drums")
    func trustsNamesOfTightBand() {
        let all: [String] = ["Song", "Song no drums", "Song kit"]
        let tight: Sound = .init(strokes: all, wholes: ["Song": ["Song no drums", "Song kit"]])
        #expect(Self.pairs(all, with: tight) == [["Song no drums", "Song kit"]])
        #expect(Self.pairs(["Song", "Song no drums"], with: tight) == [["Song no drums", nil]])

        let quiet: [String] = ["Song", "One", "Two"]
        let late: Sound = .init(strokes: quiet, wholes: ["Song": ["One", "Two"]], late: ["Two"])
        #expect(Self.pairs(quiet, with: late) == [["Two", "One"]])
        #expect(Self.pairs(["Song", "Two"], with: late) == [["Two", nil]])

        let others: [String] = ["Song", "Song Drums", "Song rest"]
        let named: Sound = .init(strokes: others, wholes: ["Song": ["Song Drums", "Song rest"]])
        #expect(Self.pairs(others, with: named) == [["Song rest", "Song Drums"]])
    }

    @Test("[SR-175d1b/AK-v2t0] leaves the recordings of other songs alone")
    func leavesOtherSongs() {
        let lengths: [String: Double] = ["Beta": 203, "Gamma": 240]
        for strokes: [String] in [["Alpha"], []] {
            let sound: Sound = .init(strokes: strokes, wholes: [:], lengths: lengths)
            for others: [String] in [["Beta", "Gamma"], ["Beta"], ["Gamma"]] {
                #expect(Self.pairs(["Alpha"] + others, with: sound, for: "Alpha.mid") == [["Alpha", nil]])
            }
        }
        let sound: Sound = .init(strokes: ["Alpha"], wholes: ["Beta": ["Gamma"]], lengths: lengths)
        #expect(Self.pairs(["Alpha", "Gamma"], with: sound) == [["Alpha", nil]])
        #expect(Self.pairs(["Alpha", "Beta", "Gamma"], with: sound, for: "Alpha.mid") == [["Alpha", nil]])
        #expect(Self.pairs(["Alpha Drums", "Gamma"], with: sound, for: "Alpha.mid") == [[nil, "Alpha Drums"]])
    }

    @Test("[SR-175d1b/AK-k9ty] knows the song without its drums by its length or its name")
    func knowsBand() {
        let lengths: [String: Double] = ["Beat": 196, "Drums": 170, "Song Drums": 170]
        let sound: Sound = .init(strokes: Array(lengths.keys), wholes: [:], lengths: lengths)

        #expect(Self.pairs(["Beat", "Song"], with: sound) == [["Song", "Beat"]])
        #expect(Self.pairs(["Beat", "Backing"], with: sound, for: "Beat.mid") == [["Backing", "Beat"]])
        #expect(Self.pairs(["Drums", "Song"], with: sound, for: "Drums.mid") == [["Song", "Drums"]])
        #expect(Self.pairs(["Drums", "Backing"], with: sound) == [["Backing", "Drums"]])
        #expect(Self.pairs(["Song Drums", "Song"], with: sound) == [["Song", "Song Drums"]])
        let named: Set<[String?]> = Self.pairs(["Song Drums", "Backing"], with: sound, for: "Song.mid")
        #expect(named == [["Backing", "Song Drums"]])
    }

    @Test("[SR-175d1b/AK-dggr] takes no recording that it cannot read in place of one that it can read")
    func leavesDamagedFile() {
        let sound: Sound = .init(strokes: ["Song"], wholes: [:], damaged: ["Take 2"])
        #expect(Self.pairs(["Song", "Take 2"], with: sound) == [["Song", nil]])
    }

    @Test("[SR-175d1b/AK-v2t0] forgets what a recording held next to another one that has its own song now")
    func hearsAgain() {
        let names: [String] = ["Alpha", "Beta"]
        let sound: Sound = .init(strokes: ["Alpha"], wholes: [:])
        let heard: HeardRecordings = Self.hear(sound, in: names, for: "Alpha.mid")

        let pairing: ImportPairing = .init(
            (names + ["Alpha.mid", "Beta.mid"]).map(Self.file),
            besides: [],
            refused: [],
            hearing: Hearing([heard])
        )

        #expect(pairing.songs.map(\.name) == names)
        #expect(pairing.songs.map(\.audio) == names.map { name in Self.file(name).url })
        #expect(pairing.songs.allSatisfy { song in song.drums == nil })
    }

    @Test("[SR-175d1b/AK-byv6] listens once to the recordings that can fit, but not to very many")
    func asksOnce() {
        let own: [String] = ["Song", "Song Drums"]
        let score: ImportFile = Self.file("Song.mid")
        let few: ImportPairing = .init((own + ["Other"]).map(Self.file) + [score])
        #expect(few.hearing.questions.map(\.recordings.count) == [3])

        let others: [String] = (0..<Hearing.mostRecordings).map { index in "Other \(index)" }
        let many: ImportPairing = .init((own + others).map(Self.file) + [score])
        #expect(many.hearing.questions.map(\.recordings) == [Set(own.map(Self.file).map(\.url))])
        #expect(many.leftovers.map(\.name) == others)
    }

    @Test("[SR-97ab35/AK-rrd4] puts a file that the drummer refused only into a song with its name")
    func respectsChoice() {
        let score: ImportFile = Self.file("Beta.mid")
        for (name, isWelcome): (String, Bool) in [("Beta", true), ("Alpha", false)] {
            let file: ImportFile = Self.file(name)
            let pairing: ImportPairing = .init(
                [score, file],
                besides: [],
                refused: [file.url],
                hearing: Hearing([])
            )
            #expect(pairing.songs.map(\.audio) == [isWelcome ? file.url : nil])
            #expect(pairing.leftovers.isEmpty == isWelcome)
        }
    }

    @Test("[SR-97ab35/AK-rrd4] knows that a file can also belong to a song that the drummer put together")
    func countsFinishedSongs() {
        let file: ImportFile = Self.file("Other")
        let score: URL = Self.file("Alpha.mid").url
        let finished: SongFiles = .init(name: "Alpha", album: nil, midi: score, audio: nil, drums: nil)
        let pairing: ImportPairing = .init(
            [Self.file("Beta.mid"), file],
            besides: [finished],
            refused: [],
            hearing: Hearing([])
        )
        #expect(pairing.leftovers == [file])
    }
}
