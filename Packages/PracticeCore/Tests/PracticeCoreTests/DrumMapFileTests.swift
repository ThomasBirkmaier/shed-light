import Testing

@testable import PracticeCore

/// Checks how the app reads a drum map of Addictive Drums 2.
@Suite
struct DrumMapFileTests {
    /// Returns the map in a file with these lines.
    private static func map(_ lines: [String]) -> DrumMap? {
        DrumMapFile.drumMap(from: Array(lines.joined(separator: "\r\n").utf8))
    }

    @Test("[SR-ead2c3/AK-hk0p] gives each key the instrument of its stroke")
    func keys() {
        let map = Self.map([
            "{", "  MAP_Global_Vel_Hi = 1,", "  MAP_KeyMap_036 = 1,", "  MAP_KeyMap_038 = 3,",
            "  MAP_KeyMap_042 = 10,", "  MAP_KeyMap_046 = 16,", "  MAP_KeyMap_052 = 23,",
            "  MAP_KeyMap_053 = 22,", "  MAP_KeyMap_060 = 69", "}"
        ])

        #expect(
            map?.instruments == [
                36: .kick, 38: .snare, 42: .hiHatClosed, 46: .hiHatOpen, 52: .ride, 53: .rideBell, 60: .china
            ]
        )
    }

    @Test("[SR-ead2c3/AK-h5cb] leaves a key without an instrument if its stroke is no drum")
    func otherStrokes() {
        let map = Self.map([
            "MAP_KeyMap_036 = 1", "MAP_KeyMap_039 = 0", "MAP_KeyMap_115 = 24", "MAP_KeyMap_116 = 500"
        ])

        #expect(map?.instruments == [36: .kick])
    }

    @Test(
        "[SR-ead2c3/AK-rcpc] finds no map in another file",
        arguments: [
            "", "MThd", "MAP_KeyMap_036 = 0", "MAP_KeyMap_ = 1", "MAP_KeyMap_200 = 1", "MAP_KeyMap_036 = one",
            "MAP_KeyMap_036 = 24", "MAP_KeyMap_036 = 500"
        ])
    func otherFile(text: String) {
        #expect(DrumMapFile.drumMap(from: Array(text.utf8)) == nil)
        #expect(DrumMapFile.drumMap(from: Array(text.utf8) + [0xFF, 0xFE]) == nil)
    }
}
