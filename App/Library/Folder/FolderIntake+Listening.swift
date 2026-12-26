import Foundation
import PracticeCore
import SongFolder

/// Finds out which files belong together if their names do not say it.
extension FolderIntake {
    /// Tells in which MIDI files the app finds the strokes that sound in a recording.
    ///
    /// - Parameters:
    ///   - comparison: The recording and the MIDI files.
    ///   - copies: The places of these files, that of the recording first.
    ///   - drumMap: The drum of each key.
    /// - Returns: What the app heard. A file that it cannot read has nothing in common with the others.
    private static func listen(
        to comparison: Comparison,
        in copies: [URL],
        drumMap: DrumMap
    ) async -> RecordingFacts {
        guard let recording: URL = copies.first,
            let analysis: RecordingAnalysis = try? await RecordingAnalysis.listen(to: recording).analysis
        else {
            return RecordingFacts(duration: 0, title: nil, scores: [])
        }
        var sounding: Set<FolderFile> = []
        for (score, file): (FolderFile, URL) in zip(comparison.scores, copies.dropFirst()) {
            let song: SongReading? = try? await SongReader.read(
                file,
                recording: analysis,
                drumMap: drumMap,
                after: .unmeasured
            )
            if song?.alignment?.isReliable == true {
                sounding.insert(score)
            }
        }
        return RecordingFacts(
            duration: analysis.duration,
            title: await SongTags.read(from: recording).title,
            scores: sounding
        )
    }

    /// Finds out by their sound what the recordings of a song hold.
    ///
    /// - Parameters:
    ///   - group: The files of the song.
    ///   - copies: The places at which the app can read them.
    ///   - drumMap: The drum of each key.
    /// - Returns: What the app heard, or nothing if it cannot ask.
    private static func listen(
        to group: SongGroup,
        in copies: [URL],
        drumMap: DrumMap
    ) async -> HeardRecordings? {
        guard let question: SoundQuestion = group.question(about: copies) else {
            return nil
        }
        let heard: HeardRecordings = await .listen(for: question, drumMap: drumMap, by: RecordingEar())
        return group.original(of: heard, in: copies)
    }

    /// Compares each waiting MIDI file with the recordings beside it, so that the next plan can join them.
    ///
    /// - Parameters:
    ///   - look: The content of the folder.
    ///   - isOutdated: Tells whether a newer look has come, which goes first.
    /// - Throws: `FolderError.changed` if one of the files or the look is not the newest one, or the error of the
    ///   system.
    func listen(to look: FolderLook, unless isOutdated: () -> Bool) async throws {
        matches = []
        var found: [SongChange] = []
        for puzzle: PuzzlingFiles in plan(for: look).puzzles {
            var facts: [FolderFile: RecordingFacts] = [:]
            for recording: FolderFile in puzzle.recordings {
                facts[recording] = try await listen(
                    to: Comparison(recording: recording, scores: puzzle.scores),
                    of: look,
                    unless: isOutdated
                )
            }
            var songs: [SongGroup: HeardRecordings] = [:]
            for group: SongGroup in puzzle.groups(by: facts) where group.recordings.count > 1 {
                songs[group] = try await listen(to: group, of: look, unless: isOutdated)
            }
            found += puzzle.matches(by: facts, heard: songs)
        }
        matches = found
    }

    /// Finds the most likely songs of the files that belong to no song for sure.
    ///
    /// - Parameters:
    ///   - look: The content of the folder.
    ///   - isOutdated: Tells whether a newer look has come, which goes first.
    /// - Returns: What the library takes if the drummer agrees.
    /// - Throws: `FolderError.changed` if one of the files or the look is not the newest one, or the error of the
    ///   system.
    func suggestions(for look: FolderLook, unless isOutdated: () -> Bool) async throws -> [SongChange] {
        let files: [FolderFile] = plan(for: look).unplaced
        heard = heard.filter { comparison, _ in files.contains(comparison.recording) }
        var facts: [FolderFile: RecordingFacts] = .init(
            uniqueKeysWithValues: heard.map { comparison, facts in (comparison.recording, facts) }
        )
        for file: FolderFile in files where file.kind == .audio && file.isHere && facts[file] == nil {
            facts[file] = try await listen(
                to: Comparison(recording: file, scores: []),
                of: look,
                unless: isOutdated
            )
        }
        let songs: [KnownSong] = shelf.library.songs.map { song in
            KnownSong(
                id: song.id,
                names: [song.title, song.fileName],
                duration: song.summary.recordingDuration,
                hasDrums: shelf.hasDrumRecording(song.id)
            )
        }
        return SuggestionFinder(songs: songs, facts: facts).suggestions(for: files)
    }

    /// Listens to a recording as soon as no song plays, unless the app has done so before.
    ///
    /// Listening takes long, so a newer look or an answer of the drummer does not wait for all recordings.
    private func listen(
        to comparison: Comparison,
        of look: FolderLook,
        unless isOutdated: () -> Bool
    ) async throws -> RecordingFacts {
        if let known: RecordingFacts = heard[comparison] {
            return known
        }
        let files: [FolderFile] = [comparison.recording] + comparison.scores
        let facts: RecordingFacts = try await read(files, of: look, unless: isOutdated) { copies, map in
            await Self.listen(to: comparison, in: copies, drumMap: map)
        }
        heard = heard.filter { other, _ in other.recording != comparison.recording }
        heard[comparison] = facts
        return facts
    }

    /// Compares the recordings of a song as soon as no song plays, unless the app has done so before.
    private func listen(
        to group: SongGroup,
        of look: FolderLook,
        unless isOutdated: () -> Bool
    ) async throws -> HeardRecordings? {
        if let known: HeardRecordings = compared[group] {
            return known
        }
        let heard: HeardRecordings? = try await read(
            group.files,
            of: look,
            unless: isOutdated
        ) { copies, map in
            await Self.listen(to: group, in: copies, drumMap: map)
        }
        compared = compared.filter { other, _ in other.score.place != group.score.place }
        compared[group] = heard
        return heard
    }

    /// Reads copies of some files as soon as no song plays, unless a newer look has come.
    private func read<Outcome>(
        _ files: [FolderFile],
        of look: FolderLook,
        unless isOutdated: () -> Bool,
        _ use: ([URL], DrumMap) async throws -> Outcome
    ) async throws -> Outcome {
        let map: DrumMap? = try await drumMap(around: files.first?.place.folders ?? [], of: look)
        await waitForPause()
        guard !isOutdated() else {
            throw FolderError.changed
        }
        return try await look.withCopies(of: files) { copies in
            try await use(copies, map ?? shelf.library.drumMap)
        }
    }
}
