/// One channel of one track of a MIDI file.
struct MIDIPart: Hashable {
    /// The channel that General MIDI reserves for drums, counted from 0.
    static let drumChannel: UInt8 = 9

    /// The number of the track in the file, counted from 0.
    let track: Int

    /// The number of the channel, counted from 0.
    let channel: UInt8

    /// Tells whether the part uses the channel for drums.
    var isOnDrumChannel: Bool { channel == Self.drumChannel }
}
