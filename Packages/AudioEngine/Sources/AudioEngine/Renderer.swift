internal import AudioCore

/// Writes the output of an engine.
///
/// The audio callback holds this value, and with it the engine: a device can ask for sound a moment
/// longer than anybody else needs the engine.
@safe
public struct Renderer: Sendable {
    // The engine takes calls from the audio callback and from other threads at once.
    nonisolated(unsafe) private let core: OpaquePointer
    // Only keeps the core alive. The audio callback uses the core itself, which costs no counting.
    private let engine: Engine

    init(of engine: Engine, core: OpaquePointer) {
        self.engine = engine
        unsafe self.core = core
    }

    /// Writes the next frames to both sides; for the audio callback.
    ///
    /// It never waits and never allocates. `hostTime` is when the first frame leaves the callback.
    @unsafe
    public func render(
        left: UnsafeMutablePointer<Float>,
        right: UnsafeMutablePointer<Float>,
        frameCount: UInt32,
        hostTime: UInt64
    ) {
        unsafe sl_engine_render(core, left, right, frameCount, hostTime)
    }
}
