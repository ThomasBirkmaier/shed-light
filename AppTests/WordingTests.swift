import Notation
import PracticeCore
import Testing

@testable import ShedLoop

/// Checks the names of the places in a song and of its bars.
@Suite("Wording")
struct WordingTests {
    /// The song that the tests practice.
    private let rehearsal: Rehearsal = .init()

    /// The song.
    private var song: Song { rehearsal.model.session.song }
    /// The words for the state of practicing.
    private var wording: PracticeWording { PracticeWording(session: rehearsal.model.session) }

    /// What stands in the bars of the song when their hits are hidden.
    private var captions: [String?] { SongPicture(song).measures.map { measure in measure.caption?.text } }

    @Test("[SR-daf96f/AK-bx39] names all bars of a loop")
    func namesLoop() throws {
        rehearsal.model.send(.addLoop(rehearsal.bars(6, to: 8)))
        let loop: Spot = try #require(rehearsal.ownLoops.first)

        #expect(wording.fullPlace(of: loop) == "Verse, bars 2 to 4")
        #expect(song.pictureBarIndices(of: loop) == 5...7)
    }

    @Test("[SR-daf96f/AK-nhs7] names both sides of a change")
    func namesChange() throws {
        let change: Spot = try #require(song.spots.first { spot in spot.kind == .transition })

        #expect(wording.fullPlace(of: change) == "end of Break, into Storm")
        #expect(song.pictureBarIndices(of: change) == 23...24)
    }

    @Test("[SR-daf96f/AK-zmft] names the bar of a fill and what follows it")
    func namesFill() throws {
        let fill: Spot = try #require(song.spots.first { spot in spot.kind == .fill })

        #expect(wording.fullPlace(of: fill) == "Intro, bar 4, into Verse")
    }

    @Test("[SR-29f155/AK-qtkw] names the first bar of a section and counts the others")
    func namesBars() {
        #expect(captions.prefix(6) == ["Intro", "2", "3", "4 Fill", "Verse", "2"])
        #expect(captions[12] == "Chorus 1")
    }
}
