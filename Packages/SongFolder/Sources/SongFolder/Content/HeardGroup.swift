/// The recordings of a song in the folder, and what the app heard in them.
///
/// Nobody looks at the parts before the song comes in, unlike after an import by hand. So this finds only the parts
/// that the sound and the names of the files make clear.
struct HeardGroup {
    /// The recordings that belong to the song.
    let recordings: [FolderFile]
    /// Those in which the strokes of the MIDI file do not surely sound.
    let silent: Set<FolderFile>
    /// What the recordings have in common.
    let heard: HeardRecordings

    /// Says what each recording holds, or returns nothing if that is not clear for all of them.
    ///
    /// A recording of everything counts as such, also if there is none without the drums.
    func contents() -> [RecordingContent: FolderFile] {
        let wholes: [FolderFile] = wholesBySound()
        guard let whole: FolderFile = wholes.first ?? wholeByName() else {
            return split(recordings, isBesideWhole: false)
        }
        let parts: [FolderFile] = recordings.filter { file in file != whole }
        if parts.map(\.namedPart) == [.band], whole.namedPart == .drums {
            // Two recordings also share sound if a click is in both.
            return [.band: parts[0], .drums: whole]
        }
        // Without the strokes and without a common sound, only the same length speaks for a recording.
        let isOneSong: Bool = parts.allSatisfy { part in
            wholes.isEmpty || !silent.contains(part) || sounds(part, in: whole) || sounds(whole, in: part)
        }
        guard wholes.count <= 1, isOneSong else {
            return [:]
        }
        var contents: [RecordingContent: FolderFile] = split(parts, isBesideWhole: true)
        if !contents.isEmpty {
            contents[.everything] = whole
        }
        return contents
    }

    /// Finds the recordings that hold another one, but not those that are only the drums in one of everything.
    private func wholesBySound() -> [FolderFile] {
        let wholes: [FolderFile] = recordings.filter { file in
            recordings.contains { other in holds(file, other) }
                && !recordings.contains { other in sounds(file, in: other) && !sounds(other, in: file) }
        }
        let sure: [FolderFile] = wholes.filter { file in !silent.contains(file) }
        return sure.isEmpty ? wholes : sure
    }

    /// Finds the only recording with the strokes whose name says no part, if another name says that it is the drums.
    ///
    /// The drums do not sound sample by sample in the recording of everything if each export plays other samples.
    private func wholeByName() -> FolderFile? {
        let nameless: [FolderFile] = recordings.filter { file in
            !silent.contains(file) && file.namedPart == nil
        }
        let hasDrums: Bool = recordings.contains { file in file.namedPart == .drums }
        return hasDrums && nameless.count == 1 ? nameless.first : nil
    }

    /// Tells which recording is the drums and which one is the song without them, or nothing if that is not clear.
    private func split(_ parts: [FolderFile], isBesideWhole: Bool) -> [RecordingContent: FolderFile] {
        if let part: FolderFile = parts.first, parts.count == 1 {
            return content(of: part).map { content in [content: part] } ?? [:]
        }
        for drums: FolderFile in parts {
            for band: FolderFile in parts where band != drums {
                let isNamed: Bool =
                    drums.namedPart == .drums || isBesideWhole && band.namedPart == .band
                let isHeard: Bool = !silent.contains(drums) && silent.contains(band)
                let isAll: Bool = parts.allSatisfy([drums, band].contains)
                if isAll, isNamed || isHeard, canBe(drums: drums, band: band) {
                    return [.band: band, .drums: drums]
                }
            }
        }
        return [:]
    }

    /// Tells whether neither the names nor the strokes contradict two parts.
    private func canBe(drums: FolderFile, band: FolderFile) -> Bool {
        drums.namedPart != .band && band.namedPart != .drums && hasStrokes(drums)
            && (!silent.contains(drums) || silent.contains(band))
    }

    /// Says what the only recording beside one of everything holds, or returns nothing if its name denies its sound.
    private func content(of part: FolderFile) -> RecordingContent? {
        switch part.namedPart {
        case .band:
            .band

        case .drums:
            hasStrokes(part) ? .drums : nil

        default:
            silent.contains(part) ? .band : .drums
        }
    }

    /// Tells whether one recording holds another one.
    ///
    /// A loud song without its drums shares so much sound with the whole song that the sound alone does not say which
    /// one holds the other. Then the strokes do.
    private func holds(_ file: FolderFile, _ other: FolderFile) -> Bool {
        let hasMore: Bool = !silent.contains(file) && silent.contains(other)
        return sounds(other, in: file) && (hasMore || !sounds(file, in: other))
    }

    /// Tells whether one recording sounds in another one.
    private func sounds(_ file: FolderFile, in other: FolderFile) -> Bool {
        heard.pairs.contains(HeardRecordings.Pair(whole: other.url, part: file.url))
    }

    /// Tells whether the app found the strokes of the MIDI file in a recording, surely or not.
    private func hasStrokes(_ file: FolderFile) -> Bool { heard.facts[file.url]?.strokesStart != nil }
}
