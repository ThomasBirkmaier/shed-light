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
    /// The number of even kicks that a drummer still reads one by one.
    private static let longestReadChain: Int = 8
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

    /// Finds the times of all kicks in chains that are too long to be read one by one.
    static func longKickChains(in notes: [Note]) -> Set<Double> {
        let kicks = notes.filter { $0.drum == .kick }
        let chains = kicks.map(\.position).evenChains(within: Score.evenness).filter { chain in
            chain.step <= longestEvenStep && chain.positions.count > longestReadChain
        }
        return Set(kicks.filter(\.isCarpet).map(\.position)).union(chains.flatMap(\.positions))
    }

    /// Finds the figures on one line.
    ///
    /// - Parameters:
    ///   - lane: The line.
    ///   - notes: The hits on the line in the order of their time.
    ///   - measures: The bars; no figure crosses the start of one.
    /// - Returns: The figures in the order of their time.
    static func figures(on lane: Lane, notes: [Note], measures: [Measure]) -> [Self] {
        let gaps = zip(notes, notes.dropFirst()).map { $1.position - $0.position } + [.infinity]
        var figures: [Self] = []
        var rest = zip(notes, gaps).map(SpacedNote.init)[...]
        while let first = rest.first {
            let chain = rest.prefix(evenCount(of: rest, in: measures))
            rest = rest.dropFirst(chain.count)
            let isLong = chain.count > longestReadChain || first.note.isCarpet
            for measure in measures {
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

    /// The number of hits at the start that follow each other in even steps, at least one.
    ///
    /// The last hit ends the chain, unless it starts the next figure: a faster one follows it, or the
    /// next block begins with it on a pulse.
    private static func evenCount(of hits: ArraySlice<SpacedNote>, in measures: [Measure]) -> Int {
        guard let first = hits.first, first.step <= longestEvenStep else {
            return 1
        }
        let evenSteps = hits.prefix { $0.step.isTogether(with: first.step) }.count
        guard let last = hits.dropFirst(evenSteps).first else {
            return evenSteps
        }
        let isOnPulse = measures.contains { $0.hasPulse(at: last.note.position) }
        let startsNext = last.step < first.step || (isOnPulse && last.step <= longestBlockStep)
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
            let room = min(hit.step, longestSingle, end - hit.note.position)
            return Self(lane: lane, notes: [hit.note], step: room, kind: .single, isCarpet: false)
        }
    }
}
