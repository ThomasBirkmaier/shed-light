import Foundation
import PracticeCore

@testable import ShedLoop

/// The song that comes with the app, ready for practicing without sound.
struct Rehearsal {
    /// The time that the player sees.
    let clock: TestClock
    /// What the screens show.
    let model: PracticeModel

    /// The own loops of the drummer.
    var ownLoops: [Spot] { model.session.song.spots.filter { spot in spot.kind == .loop } }

    /// Opens the song.
    init() {
        let song: Song = .init(score: DemoSong.score, audioDuration: nil, edits: .unchanged)
        let time: TestClock = .init()
        clock = time
        model = PracticeModel(
            title: DemoSong.title,
            session: PracticeSession(song: song, record: .new, settings: .standard),
            player: SilentPlayer(song: song) { time.time }
        ) { _ in
            // The tests keep nothing.
        }
    }

    /// Returns a part of the song from the start of one bar to the end of another one, counted from 1.
    func bars(_ first: Int, to last: Int) -> PositionRange {
        let bars: [PracticeBar] = model.session.song.practiceBars
        return bars[first - 1].range.lowerBound..<bars[last - 1].range.upperBound
    }

    /// Marks bars in the overview, counted from 1.
    func mark(_ first: Int, to last: Int, movesEnd: Bool) {
        model.handle(OverviewGesture.mark((first - 1)...(last - 1), movesEnd: movesEnd))
    }
}
