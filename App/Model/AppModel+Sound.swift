import AVFAudio
import Foundation
import PracticeCore
import QuartzCore

/// What the app does when the sound goes another way.
extension AppModel {
    /// The time between two looks at a song that plays while the display is dark.
    private static let unseenInterval: Duration = .milliseconds(100)

    /// The wireless device that the drummer listens with, if the app does not know yet how late it plays.
    var unmatchedDevice: OutputDevice? {
        studio?.device.flatMap { device in settings.isUnmatched(device) ? device : nil }
    }

    /// Follows changes of the sound output until the app ends.
    func watchOutput() async {
        let reasons = NotificationCenter.default
            .notifications(named: AVAudioSession.routeChangeNotification)
            .map(\.routeChangeReason)
        for await reason: AVAudioSession.RouteChangeReason? in reasons {
            routeChanged(for: reason)
        }
    }

    /// Stops the song as often as something else takes the sound, such as a call.
    func watchInterruptions() async {
        let ends = NotificationCenter.default
            .notifications(named: AVAudioSession.interruptionNotification)
            .map(\.isEndOfInterruption)
        // The end can come late, when the drummer already plays the song again.
        for await isEnd: Bool in ends where !isEnd {
            silence()
        }
    }

    /// Connects with the device again as often as the system loses all sound.
    func watchLosses() async {
        let names = NotificationCenter.default
            .notifications(named: AVAudioSession.mediaServicesWereResetNotification)
            .map(\.name)
        for await _: Notification.Name in names {
            silence()
            studio?.reconnect()
        }
    }

    /// Lets the song play on as often as a change of devices has interrupted the sound.
    func watchChanges() async {
        let names = NotificationCenter.default
            .notifications(named: .AVAudioEngineConfigurationChange)
            .map(\.name)
        for await _: Notification.Name in names {
            soundInterrupted()
        }
    }

    /// Creates what gets the sound of the open song ready.
    func makeLoader(for studio: Studio) -> SoundLoader {
        SoundLoader(
            open: { session, recordings in try await studio.open(session, recordings: recordings) },
            expect: { studio.expectSong() },
            // The new song has silenced the click of a measurement.
            ready: { [weak self] in self?.sync?.restart() },
            report: { [weak self] error in
                self?.stay()
                self?.problem = Problem(title: "The sound of the song could not be loaded", error: error)
            }
        )
    }

    /// Changes how much later than the system knows the sound of the present device arrives.
    func setExtraDelay(_ delay: TimeInterval) {
        guard let device: OutputDevice = studio?.device else {
            return
        }
        settings.delays[device.identifier] = delay
        studio?.extraDelay = delay
    }

    /// Stops the song and prepares a measurement of how late the sound arrives.
    func makeSync() -> SyncModel? {
        guard let studio: Studio else {
            return nil
        }
        stay()
        practice?.stop()
        let new: SyncModel = .init(
            metronome: studio.makeMetronome(),
            delay: studio.extraDelay,
            prepare: { [weak self] in self?.practice?.stop() },
            save: { [weak self] delay in self?.setExtraDelay(delay) }
        )
        sync = new
        return new
    }

    /// Goes on with the rounds of a song that plays while no screen follows it, because the display is dark.
    func followUnseen() async {
        // Notes that still roll stand from now on, and the song goes on at the place that they have reached.
        practice?.handle(.endScrub)
        while !Task.isCancelled, let practice: PracticeModel, practice.session.isPlaying || isGoingOn {
            _ = practice.follow(at: CACurrentMediaTime())
            try? await Task.sleep(for: Self.unseenInterval)
        }
        if !Task.isCancelled {
            sync?.stop()
            studio?.rest()
        }
    }

    /// Stops everything that sounds.
    func silence() {
        stay()
        practice?.stop()
        sync?.stop()
    }

    /// Reacts to another output: a song never plays on when its device goes away.
    private func routeChanged(for reason: AVAudioSession.RouteChangeReason?) {
        if reason == .oldDeviceUnavailable {
            silence()
        }
        deviceChanged(to: Studio.currentDevice)
    }

    /// Lets a song play on after a change of devices, unless the change has to stop it.
    private func soundInterrupted() {
        deviceChanged(to: Studio.currentDevice)
        sync?.restart()
        if practice?.session.isPlaying == true {
            studio?.wake()
        }
    }

    /// Uses the delay of the device that the drummer listens with now, and stops a song that would sound from the
    /// speaker in place of headphones.
    ///
    /// The system tells in no fixed order that the sound broke off and that it takes another way, so the first of both
    /// that names the new device has to stop the song.
    func deviceChanged(to device: OutputDevice?) {
        let old: OutputDevice? = studio?.device
        if old?.isSpeaker == false, device?.isSpeaker != false {
            silence()
        }
        let delay: TimeInterval = device.map(settings.extraDelay(of:)) ?? 0
        studio?.updateDevice(to: device)
        studio?.extraDelay = delay
        if device != old {
            sync?.changeDevice(delay: delay)
        }
    }
}
