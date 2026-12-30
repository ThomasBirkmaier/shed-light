import AVFAudio

extension Notification {
    /// Why the sound takes another way, or nothing if the notification is about something else.
    nonisolated var routeChangeReason: AVAudioSession.RouteChangeReason? {
        (userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt)
            .flatMap(AVAudioSession.RouteChangeReason.init)
    }

    /// Tells whether something else gives the sound back that it took.
    nonisolated var isEndOfInterruption: Bool {
        // This is the value of `AVAudioSession.InterruptionType.ended`. That type is deprecated, and what takes its
        // place needs iOS 27.
        userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == 0
    }
}
