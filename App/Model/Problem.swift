/// Something that went wrong while the app keeps running, in words for a drummer.
struct Problem: Equatable {
    /// What did not work.
    let title: String
    /// Why, and what helps.
    let message: String

    /// Describes something that went wrong for a known reason.
    init(title: String, message: String) {
        self.title = title
        self.message = message
    }

    /// Describes an error.
    init(title: String, error: any Error) {
        self.init(title: title, message: ErrorWords.text(for: error))
    }
}
