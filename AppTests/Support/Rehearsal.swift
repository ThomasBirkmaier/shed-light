import PracticeCore

@testable import ShedLoop

/// The song that comes with the app, ready for practicing without sound.
struct Rehearsal {
    /// The time that the player sees.
    let clock: TestClock
    /// What the screens show.
    let model: PracticeModel
    /// What the app keeps of the song.
    let kept: KeptSession = .init()

    /// Opens the song.
    init() {
        let song: Song = .init(
            file: DemoSong.score,
            placement: .unmeasured,
            audioDuration: nil,
            edits: .unchanged
        )
        let time: TestClock = .init()
        clock = time
        model = PracticeModel(
            title: DemoSong.title,
            session: PracticeSession(song: song, record: .new, settings: .standard),
            player: SilentPlayer(song: song) { time.time }
        ) { [kept] session in kept.session = session }
    }

    /// Returns a part of the song from the start of one bar to the end of another one, counted from 1.
    func bars(_ first: Int, to last: Int) -> PositionRange {
        let bars: [PracticeBar] = model.session.song.practiceBars
        return bars[first - 1].range.lowerBound..<bars[last - 1].range.upperBound
    }
}
