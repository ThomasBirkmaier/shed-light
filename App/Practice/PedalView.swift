import PracticeCore
import UIKit

/// Takes the keys of a foot pedal, which works like a keyboard, as long as it is on the screen; it shows nothing.
final class PedalView: UIView {
    /// Takes what the drummer wants with the pedal.
    var handle: (StageGesture) -> Void = { _ in
        // Set by the screen that uses the pedal.
    }

    /// Tells whether the keys control the song.
    var isActive: Bool = false {
        didSet {
            if isActive != oldValue {
                listen()
            }
        }
    }

    override var canBecomeFirstResponder: Bool { isActive }

    /// The keys of the pedal.
    ///
    /// UIKit declares the property as an optional array.
    override var keyCommands: [UIKeyCommand]? { // swiftlint:disable:this discouraged_optional_collection
        [
            command(UIKeyCommand.inputLeftArrow, "Previous place"),
            command(UIKeyCommand.inputPageUp, "Previous place"),
            command(UIKeyCommand.inputRightArrow, "Next place"),
            command(UIKeyCommand.inputPageDown, "Next place"),
            command(UIKeyCommand.inputUpArrow, "Faster"),
            command(UIKeyCommand.inputDownArrow, "Slower"),
            command(" ", "Start or stop")
        ]
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        listen()
    }

    /// Takes the keys, or leaves them to others.
    private func listen() {
        if isActive, window != nil {
            becomeFirstResponder()
        } else {
            resignFirstResponder()
        }
    }

    /// Makes a key work.
    private func command(_ input: String, _ name: String) -> UIKeyCommand {
        let command: UIKeyCommand = .init(input: input, modifierFlags: [], action: #selector(press))
        command.wantsPriorityOverSystemBehavior = true
        command.discoverabilityTitle = name
        // A foot often stays on the pedal, which must not start and stop the song again and again.
        command.repeatBehavior = .nonRepeatable
        return command
    }

    /// Does what the drummer expects of a key.
    @objc
    private func press(_ command: UIKeyCommand) {
        let gesture: StageGesture? =
            switch command.input {
            case " ":
                .tap(time: ProcessInfo.processInfo.systemUptime)

            case UIKeyCommand.inputDownArrow:
                .perform(.stepTempo(-1))

            case UIKeyCommand.inputLeftArrow, UIKeyCommand.inputPageUp:
                .perform(.skip(-1))

            case UIKeyCommand.inputPageDown, UIKeyCommand.inputRightArrow:
                .perform(.skip(1))

            case UIKeyCommand.inputUpArrow:
                .perform(.stepTempo(1))

            default:
                nil
            }
        if let gesture: StageGesture {
            handle(gesture)
        }
    }
}
