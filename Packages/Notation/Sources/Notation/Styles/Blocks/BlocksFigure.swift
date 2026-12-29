/// Hits on one line that are read as one thing.
struct BlocksFigure {
    /// How the hits hang together.
    enum Kind {
        /// Fast and even: one block with divisions.
        case block
        /// Slow and even: single marks at a steady pace.
        case pulse
        /// One hit on its own.
        case single
    }

    /// The longest step in sixteenth notes that still forms a block; triplets of eighth notes do.
    static let longestBlockStep: Double = 1.34
    /// The longest step in sixteenth notes at which even hits belong together.
    private static let longestEvenStep: Double = 2.01
    /// The time in sixteenth notes for which a single hit asks at most.
    private static let longestSingle: Double = 4
    /// The smallest number of hits that make a pulse.
    private static let shortestPulse: Int = 3

    /// The line of the hits.
    let lane: Lane
    /// The hits in the order of their time, at least one.
    let notes: [Note]
    /// The step from one hit to the next in sixteenth notes.
    let step: Double
    /// How the hits hang together.
    let kind: Kind
    /// Whether the hits are part of a long chain of kicks.
    let isCarpet: Bool

    /// Finds the figures on one line.
    ///
    /// - Parameters:
    ///   - lane: The line.
    ///   - notes: The hits on the line in the order of their time.
    ///   - measures: The bars; no figure crosses the start of one.
    /// - Returns: The figures in the order of their time.
    static func figures(on lane: Lane, notes: [Note], measures: [Measure]) -> [Self] {
        let gaps = notes.indices.map { gap(after: notes[$0], in: notes[$0...], on: lane) }
        var figures: [Self] = []
        var rest = zip(notes, gaps).map(SpacedNote.init)[...]
        while let first = rest.first {
            let chain = rest.prefix(evenCount(of: rest, in: measures))
            rest = rest.dropFirst(chain.count)
            // The first hit can also be the last one of a long chain, so the next one decides.
            let isLong =
                chain.count > Score.longestReadChain || first.note.isCarpet
                || chain.dropFirst().first?.note.isInLongChain == true
            // A look at every bar for every chain would take seconds in a long song.
            let bars = measures.from(first.note.position).prefix { bar in
                chain.last.map { bar.start < $0.note.position + 1 } == true
            }
            for measure in bars {
                let members = chain.filter { measure.contains($0.note.position) }
                figures += split(
                    members,
                    until: measure.end,
                    step: first.step,
                    on: lane,
                    isCarpet: isLong && lane == .kick
                )
            }
        }
        return figures
    }

    /// The time from a hit to the next one on its line in sixteenth notes; after the last hit it never ends.
    ///
    /// The second hit of a double one does not count, or it would leave the first one no room. A quiet line shows both
    /// as signs of the same size, and on a drum the second one starts a block as if it stood alone.
    private static func gap(after note: Note, in later: ArraySlice<Note>, on lane: Lane) -> Double {
        if lane.isQuiet {
            let next = later.first { $0.moment.start > note.moment.start }
            return (next?.moment.start ?? .infinity) - note.moment.start
        }
        let next = later.first { $0.position - note.position >= Timing.doubleHit }
        return (next?.position ?? .infinity) - note.position
    }

    /// The number of hits at the start that follow each other in even steps, at least one.
    ///
    /// The last hit ends the chain, unless it starts the next figure: a faster one follows it, or the
    /// next block begins with it on a pulse. The hit after a grace note or at the end of a roll needs room of its own.
    private static func evenCount(of hits: ArraySlice<SpacedNote>, in measures: [Measure]) -> Int {
        guard let first = hits.first, first.step <= longestEvenStep else {
            return 1
        }
        let evenSteps = hits.prefix { $0.step.isTogether(with: first.step) }.count
        guard let last = hits.dropFirst(evenSteps).first else {
            return evenSteps
        }
        let isOnPulse = measures.hasPulse(at: last.note.position)
        let startsNext =
            last.step < first.step || first.step < Timing.graceNote
            || (isOnPulse && last.step <= longestBlockStep)
        return startsNext ? evenSteps : evenSteps + 1
    }

    /// Turns even hits that share a bar into figures; none of them reaches beyond the end of the bar.
    private static func split(
        _ hits: [SpacedNote],
        until end: Double,
        step: Double,
        on lane: Lane,
        isCarpet: Bool
    ) -> [Self] {
        let members = hits.map(\.note)
        if hits.count > 1, step <= longestBlockStep {
            return [Self(lane: lane, notes: members, step: step, kind: .block, isCarpet: isCarpet)]
        }
        if hits.count >= shortestPulse {
            return [Self(lane: lane, notes: members, step: step, kind: .pulse, isCarpet: false)]
        }
        return hits.map { hit in
            let position = hit.note.position
            // Such a hit is the first one of the next bar, only a little early.
            let rest = Timing.isAtEnd(position, before: end) ? longestSingle : end - position
            let room = min(hit.step, longestSingle, rest)
            return Self(lane: lane, notes: [hit.note], step: room, kind: .single, isCarpet: false)
        }
    }
}
