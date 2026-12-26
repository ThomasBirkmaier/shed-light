import PracticeCore

extension PracticeSettings {
    /// The numbers of bars that a drummer can choose before a place.
    static let leadChoices: [Int] = [0, 1, 2, 4] // swiftlint:disable:this no_magic_numbers - The choices.
    /// The numbers of bars that a drummer can choose after a place.
    static let tailChoices: [Int] = [0, 1, 2] // swiftlint:disable:this no_magic_numbers - The choices.
}
