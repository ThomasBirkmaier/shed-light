import Foundation
import Notation
import PracticeCore

extension AppSettings: Codable {
    /// The names under which the settings are stored.
    private enum CodingKeys: String, CodingKey {
        case barsPerRow
        case delays
        case openSong
        case practice
        case sound
        case staysOnItsSide
        case style
    }

    /// Reads stored settings; one that an older version of the app did not know keeps its standard value.
    init(from decoder: any Decoder) throws {
        self = .standard
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        practice = try container.decodeIfPresent(PracticeSettings.self, forKey: .practice) ?? practice
        barsPerRow = try container.decodeIfPresent(Int.self, forKey: .barsPerRow)
        staysOnItsSide = try container.decodeIfPresent(Bool.self, forKey: .staysOnItsSide) ?? staysOnItsSide
        sound = try container.decodeIfPresent(SoundSettings.self, forKey: .sound) ?? sound
        openSong = try container.decodeIfPresent(LibrarySong.ID.self, forKey: .openSong)
        delays = try container.decodeIfPresent([String: TimeInterval].self, forKey: .delays) ?? delays
        style =
            try container.decodeIfPresent(String.self, forKey: .style).flatMap(NotationStyle.init) ?? style
    }

    /// Stores the settings.
    func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(practice, forKey: .practice)
        try container.encodeIfPresent(barsPerRow, forKey: .barsPerRow)
        try container.encode(staysOnItsSide, forKey: .staysOnItsSide)
        try container.encode(sound, forKey: .sound)
        try container.encode(delays, forKey: .delays)
        try container.encodeIfPresent(openSong, forKey: .openSong)
        try container.encode(style.rawValue, forKey: .style)
    }
}
