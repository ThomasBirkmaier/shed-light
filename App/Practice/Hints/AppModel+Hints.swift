extension AppModel {
    /// Tells whether the gestures lie over the notes, because the drummer has not seen them yet.
    var showsHints: Bool { practice != nil && !isLibraryOpen && !settings.knowsGestures }

    /// Shows the notes with the gestures over them.
    func openHints() {
        settings.knowsGestures = false
        isLibraryOpen = false
    }

    /// Takes the gestures away for good.
    func closeHints() {
        settings.knowsGestures = true
    }
}
