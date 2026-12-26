/// Whether the app is light or dark.
enum Brightness: String, CaseIterable, Codable {
    /// As the whole iPhone is.
    case automatic = "Auto"

    /// Always dark.
    case dark = "Dark"

    /// Always light.
    case light = "Light"
}
