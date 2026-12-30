import Testing

import struct Foundation.URL

@testable import SongFolder

/// Checks how the app tells the song from its drums by the names of the files.
@Suite("Names of recordings")
struct PairingTests {
    /// Returns a file that exists only by name.
    private static func file(_ name: String) -> ImportFile {
        ImportFile(url: URL(filePath: "/\(name)"), kind: name.hasSuffix(".mid") ? .midi : .audio, album: nil)
    }

    /// Sorts files with the given names and returns the names for the band, the drums and the MIDI file.
    private static func pair(_ names: [String]) -> (songs: [[String?]], leftovers: [String]) {
        let pairing: ImportPairing = .init(names.map(file))
        let songs: [[String?]] = pairing.songs.map { song in
            [song.audio?.lastPathComponent, song.drums?.lastPathComponent, song.midi.lastPathComponent]
        }
        return (songs, pairing.leftovers.map(\.url.lastPathComponent))
    }

    /// Sorts files with the given names and returns only the songs.
    private static func songs(_ names: [String]) -> [[String?]] { pair(names).songs }

    @Test(
        "[SR-632eae/AK-zrbj] knows the drums by the word in the name",
        arguments: [
            ("My Song", "My Song Drums"), ("My Song", "my song_drums"), ("My Song", "My Song (Drums)"),
            ("My Song", "Drums - My Song"), ("My Song no drums", "My Song drums"),
            ("My Song wo Drums", "My Song Drums"), ("My Song Band", "My Song Drums"),
            // The iPhone writes a colon for a slash in the name of a file.
            ("My Song (w:o Click w:o Drums)", "My Song (Drums)")
        ]
    )
    func knowsDrums(band: String, drums: String) {
        for files: [String] in [
            ["\(band).mp3", "\(drums).mp3", "My Song.mid"], ["\(drums).mp3", "\(band).mp3", "My Song.mid"]
        ] {
            let result: (songs: [[String?]], leftovers: [String]) = Self.pair(files)
            #expect(result.songs == [["\(band).mp3", "\(drums).mp3", "My Song.mid"]])
            #expect(result.leftovers.isEmpty)
        }
    }

    @Test(
        "[SR-632eae/AK-rcwq] names the song without the words for the part",
        arguments: [
            ("My Song (short) wo click wo drums", "My Song (short)"), ("Drums - My Song!", "My Song!"),
            ("My Song (short w:o click w:o drums)", "My Song (short)"), ("My Song [drums]", "My Song"),
            ("My Song [short drums]", "My Song [short]"),
            ("My Song", "My Song"), ("(My) Song_Drums", "(My) Song"), ("Click", "Click"), ("Drums", "Drums")
        ]
    )
    func namesSong(name: String, title: String) {
        #expect(Self.file("\(name).wav").songTitle == title)
    }

    @Test(
        "[SR-632eae/AK-q4ht] knows the song by several things that it does without",
        arguments: [
            "without click and drums", "without click & drums", "(w:o Click + Drums)", "ohne Klick und Drums",
            "no drums or click", "no click/drums"
        ]
    )
    func knowsMissingThings(words: String) {
        // The iPhone writes a colon for a slash in the name of a file.
        let band: String = "My Song \(words.replacing("/", with: ":")).wav"
        let files: [String] = [band, "My Song Drums.wav", "My Song.mid"]

        #expect(Self.songs(files) == [files])
        #expect(Self.songs([files[1], band, files[2]]) == [files])
        #expect(Self.file(band).songTitle == "My Song")
        #expect(PartName("My Song \(words)").part == .band)
    }

    @Test(
        "[SR-632eae/AK-q4ht] knows the drums without a click",
        arguments: ["w:o click Drums", "(no click) + Drums", "Drums no click", "click & drums"]
    )
    func knowsDrumsWithoutClick(words: String) {
        #expect(PartName("My Song \(words)").part == .drums)
    }

    @Test("[SR-632eae/AK-fgc3] keeps the drums of several songs with their song")
    func sortsSeveralSongs() {
        let songs: [[String?]] = Self.songs([
            "One.mid", "Two.mid", "One.wav", "Two.wav", "Two Drums.wav", "One Drums.wav"
        ])

        #expect(songs[0] == ["One.wav", "One Drums.wav", "One.mid"])
        #expect(songs[1] == ["Two.wav", "Two Drums.wav", "Two.mid"])
    }

    @Test("[SR-ed4576/AK-t7z3] sorts songs by the numbers in their names")
    func sortsNumbers() {
        let names: [String] = (1...10).map { number in "\(number) Song.mid" }

        #expect(Self.songs(names.reversed()).map(\.last) == names)
    }

    @Test("[SR-632eae/AK-h4bb] joins the only three files, whatever their names are")
    func joinsOnlyFiles() {
        for files: [String] in [
            ["Bounce 1.wav", "Bounce 2.wav", "Export.mid"], ["Bounce 2.wav", "Bounce 1.wav", "Export.mid"],
            ["Bounce.wav", "Drums.wav", "Export.mid"],
            ["My Song.wav", "Drums final.wav", "My Song.mid"],
            ["My Song wo click wo drums.mp3", "My Song Drums.mp3", "Drums new.mid"]
        ] {
            #expect(Self.songs(files) == [files])
        }
        let reversed: [String] = ["Drums final.wav", "My Song.wav", "My Song.mid"]
        #expect(Self.songs(reversed) == [["My Song.wav", "Drums final.wav", "My Song.mid"]])
    }

    @Test(
        "[SR-632eae/AK-xt82] leaves the word drums in the title of a song",
        arguments: ["Drums of War", "Drum Solo"]
    )
    func keepsTitle(title: String) {
        let files: [String] = ["\(title).wav", "\(title) Drums.wav", "\(title).mid"]

        #expect(Self.songs(files) == [files])
        #expect(Self.songs(["\(title) no drums.wav", files[1], files[2]])[0][0] == "\(title) no drums.wav")
        #expect(files.map { name in Self.file(name).songTitle } == [title, title, title])
    }

    @Test("[SR-632eae/AK-j06w] never takes a recording of everything for the drums")
    func leavesMix() {
        let result: (songs: [[String?]], leftovers: [String]) = Self.pair([
            "Song.mid", "Song no drums.wav", "Song.wav"
        ])

        #expect(result.songs == [["Song no drums.wav", nil, "Song.mid"]])
        #expect(result.leftovers == ["Song.wav"])
    }

    @Test(
        "[SR-632eae/AK-s0w0] knows a recording with the drums in it",
        arguments: ["with", "mit", "w/", "incl."]
    )
    func knowsMix(word: String) {
        let files: [String] = ["Song \(word) drums.wav", "Song Drums.wav", "Song.mid"]

        #expect(Self.songs(files.map { name in name.replacing("/", with: ":") })[0][1] == "Song Drums.wav")
        #expect(PartName("Song \(word) drums").title == "Song")
        #expect(PartName("Song \(word) drums").part == nil)
    }

    @Test("[SR-632eae/AK-pgpy] leaves a recording of everything over next to the band and the drums")
    func leavesMixOfOnlySong() {
        let result: (songs: [[String?]], leftovers: [String]) = Self.pair([
            "Song wo click.mp3", "Song Drums.mp3", "Song wo click wo drums.mp3", "Drums new.mid"
        ])

        #expect(result.songs == [["Song wo click wo drums.mp3", "Song Drums.mp3", "Drums new.mid"]])
        #expect(result.leftovers == ["Song wo click.mp3"])
    }

    @Test("[SR-632eae/AK-m8fn] takes a recording with the name of the MIDI file for the song")
    func takesEqualName() {
        #expect(Self.songs(["Drums.mid", "Drums.wav"]) == [["Drums.wav", nil, "Drums.mid"]])
        let drums: String = "My Song Drums.wav"
        #expect(Self.songs(["My Song.mid", drums]) == [[nil, drums, "My Song.mid"]])
    }

    @Test("[SR-632eae/AK-f5g7] leaves a second version of a recording over")
    func leavesCopy() {
        let result: (songs: [[String?]], leftovers: [String]) = Self.pair([
            "Song.mid", "Song.wav", "Song.mp3", "Song Drums.wav"
        ])

        #expect(result.songs == [["Song.mp3", "Song Drums.wav", "Song.mid"]])
        #expect(result.leftovers == ["Song.wav"])
    }

    @Test("[SR-632eae/AK-xjyb] takes no two versions of one recording for the song and its drums")
    func leavesTwoVersions() {
        let result: (songs: [[String?]], leftovers: [String]) = Self.pair([
            "Export.mid", "Night.wav", "Night.mp3"
        ])

        #expect(result.songs == [[nil, nil, "Export.mid"]])
        #expect(result.leftovers == ["Night.wav", "Night.mp3"])
    }

    @Test("[SR-ed4576/AK-mmqc] gives a recording with another name to none of two MIDI files")
    func leavesStranger() {
        let result: (songs: [[String?]], leftovers: [String]) = Self.pair(["One.mid", "Two.mid", "Night.wav"])

        #expect(result.songs == [[nil, nil, "One.mid"], [nil, nil, "Two.mid"]])
        #expect(result.leftovers == ["Night.wav"])
    }

    @Test("[SR-632eae/AK-s22g] gives a recording to only one of two MIDI files that name its song")
    func usesRecordingOnce() {
        let songs: [[String?]] = Self.songs(["Song.mid", "Song Drums.mid", "Song.wav"])

        #expect(songs.compactMap(\.first).compactMap(\.self) == ["Song.wav"])
    }
}
