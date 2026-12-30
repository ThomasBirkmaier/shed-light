import Foundation
import PracticeCore
import SwiftUI
import Testing
import UIKit

@testable import ShedLight

/// Checks what the practice screen asks of the iPhone: when it stays awake, and when the keys belong to the song.
///
/// The iPhone has one lock for all screens, so these tests run one after the other.
@Suite("Practice screen on the display", .serialized)
struct PracticeDisplayTests {
    /// How long a screen gets to appear or to follow a change.
    private static let patience: Duration = .seconds(10)
    /// The time between two looks at the screen.
    private static let pause: Duration = .milliseconds(50)

    /// The files of the test.
    private let folder: WorkFolder
    /// The app that the screen belongs to.
    private let app: AppModel
    /// The song on the screen, which plays without sound.
    private let rehearsal: Rehearsal = .init()
    /// Shows the practice screen.
    private let window: UIWindow

    /// Tells whether the app keeps the iPhone from locking itself.
    private var staysAwake: Bool { UIApplication.shared.isIdleTimerDisabled }

    /// Puts the song on the screen.
    init() async throws {
        folder = try WorkFolder()
        app = AppModel(store: FileStore(folder: folder.url.appending(path: "Store")))
        let scenes: [UIWindowScene] = UIApplication.shared.connectedScenes.compactMap { scene in
            scene as? UIWindowScene
        }
        let scene: UIWindowScene = try #require(scenes.first)
        // The app around the tests has a practice screen too, which decides about the lock when it appears.
        await Self.wait { scene.windows.contains { window in Self.pedal(in: window) != nil } }
        try await Task.sleep(for: Self.pause)
        window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(
            rootView: PracticeScreen(app: app, model: rehearsal.model, hasIsland: false)
        )
        window.isHidden = false
        await Self.wait { [window] in Self.pedal(in: window) != nil }
        try await Task.sleep(for: Self.pause)
    }

    /// Waits until something is true, or until the time for it is over.
    private static func wait(for condition: () -> Bool) async {
        let clock: ContinuousClock = .init()
        let end: ContinuousClock.Instant = clock.now + patience
        while !condition(), clock.now < end {
            try? await Task.sleep(for: pause)
        }
    }

    /// Looks for the view that takes the keys of a pedal.
    private static func pedal(in view: UIView) -> PedalView? {
        view as? PedalView ?? view.subviews.compactMap { part in pedal(in: part) }.first
    }

    @Test(
        "[SR-c9b459/AK-gkpc] [SR-c9b459/AK-hy7r] keeps the iPhone awake only while a song or its count-in plays",
        arguments: [false, true]
    )
    func staysAwakeWhilePlaying(isCountIn: Bool) async {
        defer { window.isHidden = true }
        let now: TimeInterval = ProcessInfo.processInfo.systemUptime
        // The first beat of the count-in lasts for an hour, so the test sees nothing else.
        rehearsal.clock.time = isCountIn ? now + 3_600 : now
        rehearsal.model.set(\.countInBars, to: isCountIn ? 1 : 0)
        await Self.wait { !staysAwake }
        #expect(!staysAwake)

        rehearsal.model.send(.togglePlayback)
        await Self.wait { staysAwake }
        #expect(staysAwake)
        let expected: StageSign = isCountIn ? .count(1) : .nothing
        #expect(rehearsal.model.follow(at: ProcessInfo.processInfo.systemUptime).sign == expected)

        rehearsal.model.send(.togglePlayback)
        await Self.wait { !staysAwake }
        #expect(!staysAwake)
    }

    @Test("[SR-3247d4/AK-z87t] keeps the iPhone awake in a pause on request, but not in the library")
    func staysAwakeInPause() async {
        defer { window.isHidden = true }
        app.settings.keepsScreenOn = true
        await Self.wait { staysAwake }
        #expect(staysAwake)
        #expect(!rehearsal.model.session.isPlaying)

        app.isLibraryOpen = true
        await Self.wait { !staysAwake }
        #expect(!staysAwake)
    }

    @Test("[SR-c98503/AK-b2by] takes no key of a pedal while the library is open")
    func leavesKeysToLibrary() async throws {
        defer { window.isHidden = true }
        let pedal: PedalView = try #require(Self.pedal(in: window))
        await Self.wait { pedal.canBecomeFirstResponder }
        #expect(pedal.canBecomeFirstResponder)

        app.isLibraryOpen = true
        await Self.wait { !pedal.canBecomeFirstResponder }

        #expect(!pedal.canBecomeFirstResponder)
        #expect(!pedal.isFirstResponder)
    }
}
