import Foundation

/// Something that went wrong while the app keeps running, in words for a drummer.
struct Problem: Equatable {
    /// What did not work.
    let title: String
    /// Why, and what helps.
    let message: String

    /// Describes an error.
    init(title: String, error: any Error) {
        self.title = title
        message = ErrorWords.text(for: error)
    }
}
