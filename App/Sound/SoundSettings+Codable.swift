import PracticeCore

extension SoundSettings: Codable {
    /// The names under which the settings are stored.
    private enum CodingKeys: String, CodingKey {
        // An older version stored "band", which left room for drum sounds that are gone, and "drums" for these.
        case band = "recording"
        case click
        case drums = "drumRecording"
        case firstBeat
        case offbeats
        case otherBeats
    }

    /// Reads stored settings; one that an older version of the app did not know keeps its standard value.
    init(from decoder: any Decoder) throws {
        self.init()
        band.value = try decoder.setting(CodingKeys.band, or: band.value)
        drums.value = try decoder.setting(CodingKeys.drums, or: drums.value)
        click.value = try decoder.setting(CodingKeys.click, or: click.value)
        firstBeat = try decoder.setting(CodingKeys.firstBeat, or: firstBeat)
        otherBeats = try decoder.setting(CodingKeys.otherBeats, or: otherBeats)
        offbeats = try decoder.setting(CodingKeys.offbeats, or: offbeats)
    }

    /// Stores the settings; what is muted sounds again the next time.
    func encode(to encoder: any Encoder) throws {
        var container: KeyedEncodingContainer<CodingKeys> = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(band.value, forKey: .band)
        try container.encode(drums.value, forKey: .drums)
        try container.encode(click.value, forKey: .click)
        try container.encode(firstBeat, forKey: .firstBeat)
        try container.encode(otherBeats, forKey: .otherBeats)
        try container.encode(offbeats, forKey: .offbeats)
    }
}
