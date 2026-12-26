internal import AudioCore

/// Writes the output of an engine.
///
/// The audio callback holds this plain value; the engine has to outlive the callback.
@safe
public struct Renderer: @unchecked Sendable {
    // The engine takes calls from the audio callback and from other threads at once.
    private let core: OpaquePointer

    init(core: OpaquePointer) {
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
