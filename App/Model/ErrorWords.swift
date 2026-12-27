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
            "“\(name)” is not a drum map that the app can read."

        case LibraryError.unreadablePicture:
            "The app cannot read this picture. Please choose a JPEG, PNG or HEIC file."

        case LibraryError.usedName(let name):
            "Another album is already named “\(name)”."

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
            "The MIDI file has no notes."

        case .notMIDI:
            "The file is not a MIDI file."

        case .tooLong:
            "The song in the MIDI file is too long."

        case .truncated:
            "The end of the MIDI file is missing."

        case .unsupportedFormat(let format):
            "The MIDI file is in format \(format). Please export it in format 0 or 1."

        case .unsupportedTimeBase:
            "The MIDI file is timed in video frames. Please export it with timing in beats."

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
            "The app is busy. Please try again in a moment."

        case .invalidArgument:
            "The song contains something that the app cannot play."

        case .noSong:
            "No song is open."

        case .outOfMemory:
            "There is not enough memory for this song. Please close other apps."
        }
    }

    /// Returns the reason why there is no sound.
    private static func text(for error: SoundError) -> String {
        switch error {
        case .emptyRecording:
            "The audio file contains nothing that the app can play."

        case .noOutput:
            "No sound output is available."

        case .unreadableRecording(let status):
            "The app cannot read this audio file. Please export it again as WAV, AIFF, MP3 or AAC. (Error \(status))"
        }
    }

    /// Describes a place in a file whose bars are not known yet.
    private static func words(for place: PracticeCore.Position) -> String {
        "at quarter note \(place.ticks / PracticeCore.Position.ticksPerQuarter + 1)"
    }
}
