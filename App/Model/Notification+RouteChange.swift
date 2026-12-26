import AVFAudio

extension Notification {
    /// Why the sound takes another way, or nothing if the notification is about something else.
    nonisolated var routeChangeReason: AVAudioSession.RouteChangeReason? {
        (userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt)
            .flatMap(AVAudioSession.RouteChangeReason.init)
    }
}
