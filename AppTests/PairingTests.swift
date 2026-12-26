import Foundation
import Testing

@testable import ShedLoop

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

    @Test("[SR-632eae/AK-fgc3] keeps the drums of several songs with their song")
    func sortsSeveralSongs() {
        let songs: [[String?]] = Self.songs([
            "One.mid", "Two.mid", "One.wav", "Two.wav", "Two Drums.wav", "One Drums.wav"
        ])

        #expect(songs[0] == ["One.wav", "One Drums.wav", "One.mid"])
        #expect(songs[1] == ["Two.wav", "Two Drums.wav", "Two.mid"])
    }

    @Test("[SR-632eae/AK-h4bb] joins the only three files, whatever their names are")
    func joinsOnlyFiles() {
        for files: [String] in [
            ["Bounce 1.wav", "Bounce 2.wav", "Export.mid"], ["Bounce.wav", "Drums.wav", "Export.mid"],
            ["My Song.wav", "Drums final.wav", "My Song.mid"],
            ["My Song wo click wo drums.mp3", "My Song Drums.mp3", "Drums new.mid"]
        ] {
            #expect(Self.songs(files) == [files])
        }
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
}
