import Testing

@testable import PracticeCore

/// Checks what the player must do while the drummer practises.
@Suite
struct PlaybackTests {
    private static let sketch: Sketch = .threeSections

    /// Returns a session that plays the loop of the first fill.
    private static func playing(
        _ song: Song = sketch.song,
        _ change: (inout PracticeSettings) -> Void = { settings in settings = .standard }
    ) -> PracticeSession {
        PracticeSession.new(song, settings: .changed(change)).after(.setStage(.fill), .togglePlayback)
    }

    /// Returns a session after it finished this number of rounds.
    private static func finishing(_ rounds: Int, of session: PracticeSession) -> PracticeSession {
        (0..<rounds).reduce(into: session) { session, _ in _ = session.handle(.finishRound) }
    }

    // MARK: Drums

    @Test(
        "[SR-c77953/AK-jy65] plays the drums along as the drummer chose",
        arguments: [
            (DrumPlayback.alternating, [true, false, true]), (.always, [true, true, true]),
            (.never, [false, false, false])
        ]
    )
    func drums(playback: DrumPlayback, plays: [Bool]) {
        let session = Self.playing { settings in settings.drums = playback }

        #expect((0..<3).map { rounds in Self.finishing(rounds, of: session).round.playsDrums } == plays)
    }

    @Test("[SR-c77953/AK-hwc2] plays only the first bar of each section to a drummer who plays from memory")
    func memory() {
        let song = Self.sketch.song
        let fromMemory = PracticeSettings.changed { settings in settings.notation = .memory }
        let session = PracticeSession.new(song, settings: fromMemory)
        let bars = Set(session.audibleNotes.map { note in song.practiceBarIndex(at: note.position) })

        #expect(bars == [0, 8, 16])
        #expect(PracticeSession.new(song).audibleNotes == song.notes)
    }

    @Test("[SR-c77953/AK-w5hk] plays the first beat of a section from memory even if it comes early")
    func earlySectionFromMemory() {
        let fromMemory = PracticeSettings.changed { settings in settings.notation = .memory }
        var early = Self.sketch
        early.delays = Dictionary(uniqueKeysWithValues: (1..<early.bars.count).map { bar in (bar, -160) })
        let onTime = PracticeSession.new(Self.sketch.song, settings: fromMemory).audibleNotes
        let notes = PracticeSession.new(early.song, settings: fromMemory).audibleNotes

        #expect(notes.map(\.instrument) == onTime.map(\.instrument))
        #expect(notes.map(\.position.nearestSixtyFourth) == onTime.map(\.position))
    }

    @Test("[SR-c77953/AK-jrwr] plays the first bar of a section that starts while the song plays")
    func newSectionFromMemory() {
        let fromMemory = PracticeSettings.changed { settings in settings.notation = .memory }
        var session = PracticeSession.new(Self.sketch.song, settings: fromMemory).after(.togglePlayback)
        let effect = session.handle(.addSectionStart(Self.sketch.start(ofBar: 4), name: "Quiet"))
        let bars = Set(session.audibleNotes.map { note in session.song.practiceBarIndex(at: note.position) })

        #expect(effect == .update)
        #expect(bars == [0, 4, 8, 16])
    }

    // MARK: Automation

    @Test("[SR-d39184/AK-wvms] plays 5 percent faster after every four rounds, up to 100 percent")
    func automaticTempo() {
        let session = Self.playing { settings in settings.automation = .faster }

        #expect(Self.finishing(3, of: session).tempo == 70)
        #expect(Self.finishing(4, of: session).tempo == 75)
        #expect(Self.finishing(8, of: session).tempo == 80)
        #expect(Self.finishing(40, of: session).tempo == 100)
    }

    @Test("[SR-d39184/AK-mhnj] goes to the next place after four rounds")
    func automaticPlace() {
        let session = Self.playing { settings in settings.automation = .next }

        #expect(Self.finishing(3, of: session).spot?.number == 1)
        #expect(Self.finishing(4, of: session).spot?.number == 2)
        #expect(Self.finishing(8, of: session).spot?.number == 1)
    }

    @Test("[SR-d39184/AK-g2ck] plays the only place of a song on without another count-in")
    func onlyPlace() {
        let session = Self.playing(Sketch(bars: Sketch.phrase).song) { settings in
            settings.automation = .next
        }

        #expect(
            (0...5).map { rounds in Self.finishing(rounds, of: session).round.countInBeats }
                == [4, 0, 0, 0, 0, 0])
    }

    @Test("[SR-69ec7d/AK-hzjv] takes no round that got faster by itself for a confirmation")
    func automationConfirmsNothing() {
        let session = Self.finishing(40, of: Self.playing { settings in settings.automation = .faster })

        #expect(session.record.best(for: Self.sketch.song.spots[0]) == 0)
    }

    @Test("[SR-d39184/AK-rhw1] keeps the loop as it is without the automation")
    func noAutomation() {
        #expect(Self.finishing(9, of: Self.playing()).round == Self.finishing(1, of: Self.playing()).round)
    }

    @Test("[SR-d39184/AK-bmfh] counts four full rounds from the last change of the tempo")
    func tempoChange() {
        let session = Self.playing { settings in settings.automation = .faster }
        let changed = Self.finishing(3, of: session).after(.setTempo(80))

        #expect(Self.finishing(4, of: changed).tempo == 80)
        #expect(Self.finishing(5, of: changed).tempo == 85)
    }

    // MARK: Places

    @Test(
        "[SR-132622/AK-v5yn] follows the music from one bar before each place", arguments: [(57, 1), (58, 2)])
    func followsMusic(quarter: Int, number: Int) {
        let session = PracticeSession.new(Self.sketch.song)
            .after(.togglePlayback, .reach(Position(ticks: quarter * Position.ticksPerQuarter)))

        #expect(session.spot?.number == number)
        #expect(session.sectionIndex == 1)
    }

    @Test("[SR-132622/AK-fsy4] offers only the places of the section")
    func placesOfSection() {
        let session = PracticeSession.new(Self.sketch.song)
            .after(.setStage(.section), .selectSection(1), .togglePlayback)

        #expect(session.spot?.number == 2)
        #expect(session.after(.reach(Self.sketch.start(ofBar: 8))).spot?.number == 2)
    }

    @Test("[SR-63d56d/AK-nqc4] goes back to the whole song four bars before the place")
    func backToSong() {
        let session = Self.playing().after(.skip(1), .setStage(.song))

        #expect(session.stage == .song)
        #expect(session.round.ranges == [Self.sketch.start(ofBar: 11)..<Self.sketch.song.end])
    }

    @Test("[SR-63d56d/AK-czs5] goes back to the start of the song from a place in its first bars")
    func backToStart() {
        let song = Sketch(bars: [Sketch.groove, Sketch.fill] + Sketch.plainPhrase).song

        #expect(Self.playing(song).after(.setStage(.song)).position == .zero)
    }

    @Test("[SR-07c14e/AK-qz3q] goes on with the first place after the last one")
    func skipPlaces() {
        let session = Self.playing()

        #expect([1, 2, 3, -1].map { count in session.after(.skip(count)).spot?.number } == [2, 1, 2, 2])
        #expect(session.after(.skip(.max)).stage == .fill)
        #expect(session.after(.skip(.min)).stage == .fill)
    }

    @Test("[SR-07c14e/AK-ym72] goes to other sections, in the whole song only up to the last one")
    func skipSections() {
        let song = PracticeSession.new(Self.sketch.song)
        let section = song.after(.setStage(.section))

        #expect([1, 2, 3, -1].map { count in section.after(.skip(count)).sectionIndex } == [1, 2, 0, 2])
        #expect([1, 2, 3, -1].map { count in song.after(.skip(count)).sectionIndex } == [1, 2, 2, 0])
        #expect(song.after(.skip(1)).position == Self.sketch.start(ofBar: 8))
        #expect(song.after(.skip(.max), .skip(.min)).position == .zero)
    }

    // MARK: Tempo

    @Test(
        "[SR-4198c2/AK-sf15] plays at 30 to 120 percent",
        arguments: [(1, 30), (30, 30), (101, 101), (500, 120)])
    func tempoLimits(tempo: Int, played: Int) {
        #expect(Self.playing().after(.setTempo(tempo)).round.tempo == played)
    }

    @Test(
        "[SR-4198c2/AK-tg2j] goes to the next multiple of 5 percent",
        arguments: [(72, 1, 75), (72, -1, 70), (75, 1, 80), (75, -2, 65), (72, .max, 120), (72, .min, 30)]
    )
    func tempoSteps(tempo: Int, steps: Int, played: Int) {
        #expect(Self.playing().after(.setTempo(tempo), .stepTempo(steps)).tempo == played)
    }

    @Test("[SR-4198c2/AK-hdy5] changes the tempo without another start")
    func tempoWhilePlaying() {
        var session = Self.playing()
        let effects = [session.handle(.setTempo(80)), session.handle(.setTempo(80))]

        #expect(effects == [.update, .nothing])
        #expect(session.round.tempo == 80)
        #expect(session.nextRound?.tempo == 80)
    }

    // MARK: Start and end

    @Test("[SR-c1ab85/AK-mvds] starts the whole song at the last bar line and a loop at its start")
    func start() {
        var song = PracticeSession.new(Self.sketch.song)
        let place = Self.sketch.start(ofBar: 9).advanced(by: 5)
        let effect = song.perform(.goTo(place), .togglePlayback)

        #expect(effect == .restart)
        #expect(song.isPlaying)
        #expect(song.round.ranges == [Self.sketch.start(ofBar: 9)..<Self.sketch.song.end])
        #expect(Self.playing().position == Self.sketch.start(ofBar: 6))
    }

    @Test("[SR-c1ab85/AK-xqvf] goes on from a bar line when the drummer goes to another place")
    func jump() {
        let playing = PracticeSession.new(Self.sketch.song).after(.togglePlayback)
        let within = playing.after(.goTo(Self.sketch.start(ofBar: 9).advanced(by: 20_000)))
        let atEnd = playing.after(.goTo(Self.sketch.song.end))

        #expect(within.position == Self.sketch.start(ofBar: 9))
        #expect(within.round.ranges == [Self.sketch.start(ofBar: 9)..<Self.sketch.song.end])
        #expect(atEnd.position == .zero)
        #expect(atEnd.sectionIndex == 0)
        #expect(atEnd.round.ranges == [.zero..<Self.sketch.song.end])
    }

    @Test("[SR-c1ab85/AK-ry5r] stays at the place where the drummer stops the whole song")
    func stop() {
        var session = PracticeSession.new(Self.sketch.song)
        let place = Self.sketch.start(ofBar: 9)
        let effect = session.perform(.togglePlayback, .reach(place), .togglePlayback)

        #expect(effect == .stop)
        #expect(!session.isPlaying)
        #expect(session.position == place)
    }

    @Test("[SR-c1ab85/AK-x21k] stops at the end of the song or starts it again")
    func end() {
        let middle = PracticeAction.goTo(Self.sketch.start(ofBar: 9))
        var once = PracticeSession.new(Self.sketch.song)

        #expect(once.perform(middle, .togglePlayback) == .restart)
        #expect(once.nextRound == nil)
        #expect(once.perform(.finishRound) == .stop)
        #expect(!once.isPlaying)
        for (rule, beats) in [(CountInRule.onChange, 0), (.everyRound, 4)] {
            var again = PracticeSession.new(
                Self.sketch.song,
                settings: .changed { settings in
                    settings.repeatsSong = true
                    settings.countIn = rule
                }
            )

            #expect(again.perform(middle, .togglePlayback, .finishRound) == .nothing)
            #expect(again.isPlaying)
            #expect(again.round.ranges == [.zero..<Self.sketch.song.end])
            #expect(again.round.countInBeats == beats)
        }
    }

    @Test("[SR-c1ab85/AK-mk8m] starts a loop again only if its bars change")
    func settings() {
        var session = Self.playing()
        let louder = PracticeSettings.changed { settings in settings.drums = .never }
        let longer = PracticeSettings.changed { settings in settings.leadBars = 2 }

        #expect(session.handle(.setSettings(louder)) == .update)
        #expect(session.handle(.setSettings(longer)) == .restart)
        #expect(session.loopBars == 5..<9)
    }
}
