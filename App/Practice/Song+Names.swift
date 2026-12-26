import PracticeCore

extension Song {
    /// Returns the name of a section; sections with the same name get a number.
    func name(of section: Section) -> String {
        guard let name: String = section.name else {
            return "Part \(section.index + 1)"
        }
        let isSingle: Bool = sections.count { other in other.name == name } == 1
        return isSingle ? name : "\(name) \(section.occurrence)"
    }
}
