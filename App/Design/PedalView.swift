import UIKit

/// A view that takes the keys of a foot pedal, which works like a keyboard, as long as it is on the screen.
class PedalView: UIView {
    /// Takes what the drummer wants with the pedal.
    var pressed: (StageGesture) -> Void = { _ in
        // Set by the screen that shows the view.
    }

    override var canBecomeFirstResponder: Bool { true }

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
            command(" ", "Start or stop"),
            command("\r", "Got it")
        ]
    }

    override func didMoveToWindow() {
        super.didMoveToWindow()
        if window != nil {
            becomeFirstResponder()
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
                .toggle

            case "\r":
                .confirm

            case UIKeyCommand.inputDownArrow:
                .stepTempo(-1)

            case UIKeyCommand.inputLeftArrow, UIKeyCommand.inputPageUp:
                .skip(-1)

            case UIKeyCommand.inputPageDown, UIKeyCommand.inputRightArrow:
                .skip(1)

            case UIKeyCommand.inputUpArrow:
                .stepTempo(1)

            default:
                nil
            }
        if let gesture: StageGesture {
            pressed(gesture)
        }
    }
}
