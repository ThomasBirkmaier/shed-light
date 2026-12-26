/// What a click sounds like.
///
/// The raw value is the name that a drummer reads. The settings are stored with it, so it stays the same.
enum ClickTimbre: String, CaseIterable, Codable {
    case beep = "Beep"
    case bell = "Bell"
    case stick = "Stick"
    case wood = "Wood"
}
