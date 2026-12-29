import Foundation
import Notation
import PracticeCore

extension AppSettings: Codable {
    /// The names under which the settings are stored.
    private enum CodingKeys: String, CodingKey {
        case brightness
        case delays
        case keepsScreenOn
        case knowsGestures
        case knowsIsland
        case levels
        case openList
        case openSong
        case practice
        case sound
        case staysOnItsSide
        case style
        case zoom
    }

    /// Reads stored settings; one that an older version of the app did not know keeps its standard value.
    init(from decoder: any Decoder) throws {
        self = .standard
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        practice = try container.decodeIfPresent(PracticeSettings.self, forKey: .practice) ?? practice
        zoom = try container.decodeIfPresent(Double.self, forKey: .zoom) ?? zoom
        brightness = try container.decodeIfPresent(Brightness.self, forKey: .brightness) ?? brightness
        staysOnItsSide = try container.decodeIfPresent(Bool.self, forKey: .staysOnItsSide) ?? staysOnItsSide
        keepsScreenOn = try container.decodeIfPresent(Bool.self, forKey: .keepsScreenOn) ?? keepsScreenOn
        knowsGestures = try container.decodeIfPresent(Bool.self, forKey: .knowsGestures) ?? knowsGestures
        knowsIsland = try container.decodeIfPresent(Bool.self, forKey: .knowsIsland) ?? knowsIsland
        sound = try container.decodeIfPresent(SoundSettings.self, forKey: .sound) ?? sound
        levels =
            try container.decodeIfPresent([LibrarySong.ID: SongLevels].self, forKey: .levels) ?? levels
        openSong = try container.decodeIfPresent(LibrarySong.ID.self, forKey: .openSong)
        openList = try container.decodeIfPresent(OpenList.self, forKey: .openList)
        delays = try container.decodeIfPresent([String: TimeInterval].self, forKey: .delays) ?? delays
        style =
            try container.decodeIfPresent(String.self, forKey: .style).flatMap(NotationStyle.init) ?? style
    }

    /// Stores the settings.
    func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(practice, forKey: .practice)
        try container.encode(zoom, forKey: .zoom)
        try container.encode(brightness, forKey: .brightness)
        try container.encode(staysOnItsSide, forKey: .staysOnItsSide)
        try container.encode(keepsScreenOn, forKey: .keepsScreenOn)
        try container.encode(knowsGestures, forKey: .knowsGestures)
        try container.encode(knowsIsland, forKey: .knowsIsland)
        try container.encode(sound, forKey: .sound)
        try container.encode(levels, forKey: .levels)
        try container.encode(delays, forKey: .delays)
        try container.encodeIfPresent(openSong, forKey: .openSong)
        try container.encodeIfPresent(openList, forKey: .openList)
        try container.encode(style.rawValue, forKey: .style)
    }
}
