/// Where the audio callback is.
public struct Clock: Hashable, Sendable {
    /// The first frame of the newest block, counted since the engine was created.
    public var frame: UInt64
    /// The host time given to the renderer for that block.
    public var hostTime: UInt64

    /// Creates a clock.
    public init(frame: UInt64, hostTime: UInt64) {
        self.frame = frame
        self.hostTime = hostTime
    }
}
