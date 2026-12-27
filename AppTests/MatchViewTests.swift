import Testing
import UIKit

@testable import ShedLight

/// Checks how the picture of the notes and their recording lives with the page around it.
@Suite("Picture on its page")
struct MatchViewTests {
    @Test("[SR-c557c6/AK-y8pg] lets no gesture of the page take a finger off the picture")
    func keepsFinger() {
        let page: UIScrollView = .init()
        let picture: MatchView = .init()
        page.addSubview(picture)
        let own: UITapGestureRecognizer = .init()
        picture.addGestureRecognizer(own)

        #expect(!picture.gestureRecognizerShouldBegin(page.panGestureRecognizer))
        #expect(picture.gestureRecognizerShouldBegin(own))
    }
}
