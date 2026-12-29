import AVFAudio
import Foundation
import Testing

@testable import ShedLight

/// Checks what the app does when the system gives it no sound.
@Suite("App without sound")
struct AppModelSoundTests {
    /// The files of the test.
    private let folder: WorkFolder

    /// Prepares an app without any data.
    init() throws { folder = try WorkFolder() }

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

    @Test(
        "[SR-8e2669/AK-sc9f] knows a call that comes in from one that ends",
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
