import AudioEngine
import Foundation
import PracticeCore
import SongFolder

/// Says in words for a drummer why something did not work.
enum ErrorWords {
    /// Returns the reason that an error stands for.
    static func text(for error: any Error) -> String {
        switch error {
        case let error as MIDIImportError:
            text(for: error)

        case let error as EngineError:
            text(for: error)

        case DrumMapError.unreadable(let name):
            "“\(name)” holds no drum map that the app can read."

        case LibraryError.unreadablePicture:
            "The app cannot read this picture. Please choose a JPEG, PNG or HEIC file."

        case LibraryError.usedName(let name):
            "Another album has the name “\(name)” already."

        case let error as SoundError:
            text(for: error)

        case is FolderMemoryError, is StoredDataError:
            "A newer version of ShedLight saved this. Please update the app."

        default:
            error.localizedDescription
        }
    }

    /// Returns the reason why a MIDI file cannot become a song.
    private static func text(for error: MIDIImportError) -> String {
        switch error {
        case .damaged(let byte):
            "The MIDI file is damaged at byte \(byte)."

        case .noNotes:
            "The MIDI file holds no notes."

        case .notMIDI:
            "The file is not a MIDI file."

        case .tooLong:
            "The song in the MIDI file is too long."

        case .truncated:
            "The end of the MIDI file is missing."

        case .unsupportedFormat(let format):
            "The MIDI file has format \(format). Please export it in format 0 or 1."

        case .unsupportedTimeBase:
            "The MIDI file counts in frames of a video. Please export it with beats."

        case .unusableTempo(let place):
            "The MIDI file has a tempo that the app cannot play, \(words(for: place))."

        case .unusableTimeSignature(let place):
            "The MIDI file has a time signature that the app cannot use, \(words(for: place))."
        }
    }

    /// Returns the reason why the engine refused something.
    private static func text(for error: EngineError) -> String {
        switch error {
        case .busy:
            "The app has too much to do at once. Please try again."

        case .invalidArgument:
            "The song holds something that the app cannot play."

        case .noSong:
            "No song is open."

        case .outOfMemory:
            "The iPhone has too little memory left for this song. Please close other apps."
        }
    }

    /// Returns the reason why there is no sound.
    private static func text(for error: SoundError) -> String {
        switch error {
        case .emptyRecording:
            "The audio file holds nothing that the app can play."

        case .noOutput:
            "The iPhone offers no way to play sound."

        case .unreadableRecording(let status):
            "The app cannot read this audio file. Please export it again as WAV, AIFF, MP3 or AAC. (Error \(status))"
        }
    }

    /// Describes a place in a file whose bars are not known yet.
    private static func words(for place: PracticeCore.Position) -> String {
        "\(place.ticks / PracticeCore.Position.ticksPerQuarter) quarter notes after the start"
    }
}
