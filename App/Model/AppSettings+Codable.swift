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
        practice = try decoder.setting(CodingKeys.practice, or: practice)
        zoom = try decoder.setting(CodingKeys.zoom, or: zoom)
        brightness = try decoder.setting(CodingKeys.brightness, or: brightness)
        staysOnItsSide = try decoder.setting(CodingKeys.staysOnItsSide, or: staysOnItsSide)
        keepsScreenOn = try decoder.setting(CodingKeys.keepsScreenOn, or: keepsScreenOn)
        knowsGestures = try decoder.setting(CodingKeys.knowsGestures, or: knowsGestures)
        knowsIsland = try decoder.setting(CodingKeys.knowsIsland, or: knowsIsland)
        sound = try decoder.setting(CodingKeys.sound, or: sound)
        levels = try decoder.setting(CodingKeys.levels, or: levels)
        openSong = try decoder.setting(CodingKeys.openSong, or: nil)
        openList = try decoder.setting(CodingKeys.openList, or: nil)
        delays = try decoder.setting(CodingKeys.delays, or: delays)
        style = NotationStyle(rawValue: try decoder.setting(CodingKeys.style, or: style.rawValue)) ?? style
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
