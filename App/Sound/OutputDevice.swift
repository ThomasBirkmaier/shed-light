/// The device that the drummer listens with.
struct OutputDevice: Equatable {
    /// Tells the device from all others, also after it was disconnected.
    let identifier: String
    /// The name that the drummer knows.
    let name: String
    /// Tells whether the sound travels through the air and therefore arrives late.
    let isWireless: Bool
    /// Tells whether the sound comes out of the iPhone itself, so that everyone hears it.
    let isSpeaker: Bool
}
