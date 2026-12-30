import AVFAudio
import Foundation
import PracticeCore
import Testing

@testable import ShedLight

/// Checks what the app does when the system gives it no sound.
@Suite("App without sound")
struct AppModelSoundTests {
    /// The files of the test.
    private let folder: WorkFolder

    /// Prepares an app without any data.
    init() throws { folder = try WorkFolder() }

    /// Returns a device that the drummer can listen with.
    private static func device(_ name: String, isSpeaker: Bool) -> OutputDevice {
        OutputDevice(identifier: name, name: name, isWireless: false, isSpeaker: isSpeaker)
    }

    @Test("[SR-00f6b0/AK-wwrv] lets the drummer start a measurement again whose click got no sound")
    func stopsSilentMeasurement() async throws {
        let app: AppModel = .init(store: FileStore(folder: folder.url))
        await app.start()
        let sync: SyncModel = try #require(app.makeSync())
        sync.tap(at: 0)
        #expect(sync.isRunning)

        app.studio?.report(SoundError.noOutput)

        #expect(!sync.isRunning)
        #expect(app.problem != nil)
    }

    @Test("[SR-00f6b0/AK-zxfg] [SR-00f6b0/AK-fq2q] plays either the song or the click of a measurement")
    func playsSongOrMeasurement() async throws {
        let app: AppModel = .init(store: FileStore(folder: folder.url))
        await app.start()
        let practice: PracticeModel = try #require(app.practice)
        let sync: SyncModel = try #require(app.makeSync())
        practice.send(.togglePlayback)
        #expect(practice.session.isPlaying)

        sync.tap(at: 0)
        #expect(sync.isRunning)
        #expect(!practice.session.isPlaying)

        practice.send(.togglePlayback)
        #expect(!sync.isRunning)
        #expect(practice.session.isPlaying)
        practice.stop()
    }

    @Test("[SR-8e2669/AK-sc9f] stops the song when a call comes in", .timeLimit(.minutes(1)))
    func stopsForCall() async throws {
        let app: AppModel = .init(store: FileStore(folder: folder.url))
        await app.start()
        let practice: PracticeModel = try #require(app.practice)
        let watch: Task<Void, Never> = .immediate { await app.watchInterruptions() }
        defer { watch.cancel() }
        practice.send(.togglePlayback)
        #expect(practice.session.isPlaying)

        NotificationCenter.default.post(
            name: AVAudioSession.interruptionNotification,
            object: nil,
            userInfo: [AVAudioSessionInterruptionTypeKey: UInt(1)]
        )
        while practice.session.isPlaying {
            try await Task.sleep(for: .milliseconds(1))
        }

        #expect(!practice.session.isPlaying)
    }

    @Test("[SR-8e2669/AK-v30y] stops the song for the speaker, but not for other headphones")
    func stopsForSpeaker() async throws {
        let app: AppModel = .init(store: FileStore(folder: folder.url))
        await app.start()
        let practice: PracticeModel = try #require(app.practice)
        app.deviceChanged(to: Self.device("Headphones", isSpeaker: false))
        practice.send(.togglePlayback)

        app.deviceChanged(to: Self.device("Other headphones", isSpeaker: false))
        #expect(practice.session.isPlaying)

        app.deviceChanged(to: Self.device("Speaker", isSpeaker: true))
        #expect(!practice.session.isPlaying)

        // From now on the drummer wants the speaker, whatever the system still tells about the change.
        practice.send(.togglePlayback)
        app.deviceChanged(to: Self.device("Speaker", isSpeaker: true))
        #expect(practice.session.isPlaying)
        practice.stop()
    }

    @Test(
        "knows a call that comes in from one that ends",
        arguments: [
            ([AVAudioSessionInterruptionTypeKey: 1], false), ([AVAudioSessionInterruptionTypeKey: 0], true),
            ([:], false)
        ]
    )
    func readsInterruption(details: [String: UInt], isEnd: Bool) {
        let notification: Notification = .init(
            name: AVAudioSession.interruptionNotification,
            userInfo: details
        )

        #expect(notification.isEndOfInterruption == isEnd)
    }
}
