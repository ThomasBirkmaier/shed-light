import PracticeCore
import SwiftUI

extension Groove {
    /// The colors in the order in which a song brings its grooves.
    private static let colors: [Color] = [
        .grooveIndigo, .grooveBlue, .grooveTeal, .groovePurple, .groovePink, .grooveGreen, .grooveCyan,
        .grooveGray
    ]

    /// The color of every section with the groove.
    var color: Color { Self.colors[index % Self.colors.count] }
}
