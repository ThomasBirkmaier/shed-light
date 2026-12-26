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
        let container: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        band.value = try container.decodeIfPresent(Double.self, forKey: .band) ?? band.value
        drums.value = try container.decodeIfPresent(Double.self, forKey: .drums) ?? drums.value
        click.value = try container.decodeIfPresent(Double.self, forKey: .click) ?? click.value
        firstBeat = try container.decodeIfPresent(ClickVoice.self, forKey: .firstBeat) ?? firstBeat
        otherBeats = try container.decodeIfPresent(ClickVoice.self, forKey: .otherBeats) ?? otherBeats
        offbeats = try container.decodeIfPresent(OffbeatClick.self, forKey: .offbeats) ?? offbeats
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
