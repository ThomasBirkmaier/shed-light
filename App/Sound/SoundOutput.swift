import AVFAudio
import AudioEngine

/// Sends the sound of an engine to the device that the drummer listens with.
final class SoundOutput {
    /// The length of a piece of sound in seconds that the device asks for at once.
    nonisolated private static let bufferDuration: TimeInterval = 0.01

    /// The engine that makes the sound.
    private let renderer: Renderer
    /// The connection to the device.
    private let output: AVAudioEngine = .init()

    /// Tells whether the device takes the sound.
    var isRunning: Bool { output.isRunning }

    /// How long the sound needs from the engine to the device, in seconds, as far as the system knows.
    var latency: TimeInterval {
        let session: AVAudioSession = .sharedInstance()
        return session.outputLatency + session.ioBufferDuration
    }

    /// Connects an engine with the device.
    init(renderer: Renderer) throws {
        self.renderer = renderer
        guard let format: AVAudioFormat = .stereo else {
            throw SoundError.noOutput
        }
        let source: AVAudioSourceNode = Self.source(of: renderer, format: format)
        output.attach(source)
        if #available(iOS 27.0, *) {
            try output.connectNode(source, to: output.mainMixerNode, format: format)
        } else {
            connect(source, format: format)
        }
    }

    /// Returns the node through which the device asks the engine for sound.
    ///
    /// The device asks from a thread of its own, so nothing here belongs to the main actor.
    nonisolated private static func source(
        of renderer: Renderer,
        format: AVAudioFormat
    ) -> AVAudioSourceNode {
        unsafe AVAudioSourceNode(format: format) { _, timestamp, frameCount, buffers in
            let sides: UnsafeMutableAudioBufferListPointer = unsafe .init(buffers)
            guard let left: UnsafeMutableRawPointer = unsafe sides.first?.mData,
                let right: UnsafeMutableRawPointer = unsafe sides.last?.mData
            else {
                return kAudio_ParamError
            }
            unsafe renderer.render(
                left: left.assumingMemoryBound(to: Float.self),
                right: right.assumingMemoryBound(to: Float.self),
                frameCount: frameCount,
                hostTime: timestamp.pointee.mHostTime
            )
            return noErr
        }
    }

    /// Asks the system for the sound of the iPhone away from the main thread, because the answer can take a while.
    @concurrent
    nonisolated private static func takeSound() async throws {
        let session: AVAudioSession = .sharedInstance()
        try session.setCategory(.playback, mode: .default)
        try session.setPreferredSampleRate(Recording.sampleRate)
        try session.setPreferredIOBufferDuration(bufferDuration)
        try session.setActive(true)
    }

    /// Connects the source of the sound with the device on a system that cannot report a failure.
    @available(iOS, obsoleted: 27.0)
    @diagnose(DeprecatedDeclaration, as: ignored, reason: "The new method does not exist before iOS 27.")
    private func connect(_ source: AVAudioSourceNode, format: AVAudioFormat) {
        output.connect(source, to: output.mainMixerNode, format: format)
    }

    /// Starts to send sound, also after the system stopped it.
    ///
    /// - Throws: The error of the system if it gives no sound to this app, or `CancellationError`.
    func start() async throws {
        try await Self.takeSound()
        try Task.checkCancellation()
        if !output.isRunning {
            try output.start()
        }
    }

    /// Lets the engine take what it was told while no device asks it for sound.
    ///
    /// Otherwise each song that the drummer opens without playing it would stay in memory. The device asks for sound
    /// only while the output runs, so nobody else uses the engine at this moment.
    ///
    /// - Parameter length: The number of samples that the engine makes for nobody.
    func settle(length: Int) {
        guard !output.isRunning else {
            return
        }
        var left: [Float] = .init(repeating: 0, count: length)
        var right: [Float] = left
        left.withUnsafeMutableBufferPointer { left in
            right.withUnsafeMutableBufferPointer { right in
                guard let first: UnsafeMutablePointer<Float> = left.baseAddress,
                    let second: UnsafeMutablePointer<Float> = right.baseAddress
                else {
                    return
                }
                unsafe renderer.render(
                    left: first,
                    right: second,
                    frameCount: UInt32(length),
                    hostTime: mach_absolute_time()
                )
            }
        }
    }

    /// Stops to send sound, so that other apps can play theirs.
    func stop() {
        output.stop()
    }
}
