import Foundation

/// The pages on the web that belong to the app.
///
/// The App Store names the same addresses, so a page has to stay where it is.
enum WebPage {
    /// Says what the app does with the data of the drummer.
    static let privacy: URL? = .init(string: "https://thomasbirkmaier.github.io/shed-light/privacy.html")
    /// Answers questions and says how to reach the maker of the app.
    static let support: URL? = .init(string: "https://thomasbirkmaier.github.io/shed-light/support.html")
}
