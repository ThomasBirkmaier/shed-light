/// A song that some files can belong to, and how much speaks for it.
struct Guess {
    /// What the library takes if the drummer agrees.
    let change: SongChange
    /// How much speaks for the song; nothing speaks for one with 0.
    let evidence: Double

    /// Tells whether the drummer can agree to only one of two guesses.
    func excludes(_ other: Self) -> Bool { change.excludes(other.change) }

    /// Tells whether two guesses are about the same file.
    func sharesFile(with other: Self) -> Bool {
        !Set(change.files.values).isDisjoint(with: other.change.files.values)
    }
}
