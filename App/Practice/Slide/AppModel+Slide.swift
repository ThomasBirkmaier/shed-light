import CoreFoundation

/// The way from the notes back to the library.
extension AppModel {
    /// Tells whether the drummer sees something of the library.
    var isLibraryVisible: Bool { isLibraryOpen || slide.isPulled }

    /// Tells whether a finger that comes down at a place of the display can pull the notes aside.
    func canPullNotes(from point: CGPoint, in size: CGSize) -> Bool {
        guard let practice: PracticeModel, !isLibraryOpen, !showsHints else {
            return false
        }
        return NotesSlide.starts(at: point, in: size, isIslandLeft: practice.island.isLeft)
    }

    /// Pulls the notes aside.
    ///
    /// - Parameter way: The way of the finger away from the edge in points.
    func pullNotes(to way: CGFloat) {
        // The strip beside the camera island follows the same finger.
        practice?.island.isLocked = true
        slide.pull(to: way)
    }

    /// Lets go of the notes.
    ///
    /// - Parameter goesAside: Whether they give way to the library; else they come back.
    func releaseNotes(goesAside: Bool) {
        if goesAside {
            isLibraryOpen = true
        }
        slide.pull(to: 0)
    }

    /// Leaves the next finger to the controls again.
    func freeControls() {
        practice?.island.isLocked = false
        slide.forgetFinger()
    }
}
