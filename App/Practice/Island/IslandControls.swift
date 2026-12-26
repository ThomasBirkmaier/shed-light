import PracticeCore
import SwiftUI

/// The tempo and the levels of an iPhone on its side: small beside the camera island, and large in a black shape that
/// grows out of the island as soon as the drummer needs them.
struct IslandControls: View {
    /// How much of the shape has to be there so that a finger can use what it shows.
    private static let usableShare: Double = 0.9
    /// How much of the white the rim has that sets the shape apart from a dark ground.
    private static let rimOpacity: Double = 0.17

    /// The state of the app.
    let app: AppModel
    /// What the drummer practices.
    let model: PracticeModel
    /// Where everything stands.
    let geometry: IslandGeometry
    /// Opens the settings for the click.
    let openClick: () -> Void

    /// The part whose loudness a finger changes, or nothing if none does.
    @State private var draggedPart: LevelPart?
    /// Tells whether a finger pulls or pushes the shape.
    @GestureState private var isPulled: Bool = false
    /// Tells whether the screen is light or dark.
    @Environment(\.colorScheme)
    private var colorScheme: ColorScheme

    /// Opens and closes the shape.
    private var island: IslandModel { model.island }

    /// The tempo and the levels.
    private var values: some View {
        IslandValues(
            tempo: model.shown.beatsPerMinute,
            sound: app.settings.sound,
            parts: app.levelParts,
            draggedPart: draggedPart,
            geometry: geometry
        )
    }

    var body: some View {
        let shape: IslandShape = .init(frame: geometry.shape, radius: geometry.radius)
        let isUsable: Bool = island.isOpen && island.progress > Self.usableShare
        ZStack(alignment: .topLeading) {
            // The part of the values outside of the shape is dark on a light ground; the shape covers the rest.
            values
            shape
                .fill(.black)
                .stroke(.white.opacity(colorScheme == .dark ? Self.rimOpacity : 0))
                .gesture(pull)
                .allowsHitTesting(isUsable)
                .accessibilityHidden(true)
            ZStack(alignment: .topLeading) {
                IslandContent(
                    app: app,
                    model: model,
                    geometry: geometry,
                    draggedPart: $draggedPart,
                    openClick: openClick
                )
                .opacity(geometry.contentOpacity)
                .allowsHitTesting(isUsable)
                .accessibilityHidden(!isUsable)
                values
            }
            .clipShape(shape)
            .environment(\.colorScheme, .dark)
            handle
        }
        .sensoryFeedback(.impact(weight: .light), trigger: island.isOpen)
        .onChange(of: isPulled) {
            if !isPulled {
                // The system took the finger away, for example for a call.
                island.release(at: Date.now.timeIntervalSinceReferenceDate)
            }
        }
    }

    /// The strip beside the island: a tap there or a pull inwards opens the shape, and a tap closes it again.
    private var handle: some View {
        Color.clear
            .contentShape(.rect)
            .placed(in: geometry.reach(isOpen: island.isOpen))
            .gesture(pull)
            .accessibilityElement()
            .accessibilityLabel("Tempo and levels")
            .accessibilityValue(island.isOpen ? "open" : "closed")
            .accessibilityAddTraits(.isButton)
            .accessibilityIdentifier("island")
            .accessibilityAction { island.setOpen(!island.isOpen) }
    }

    /// A finger that pulls the shape out or pushes it back, or that only taps.
    private var pull: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .global)
            .updating($isPulled) { _, isPulled, _ in isPulled = true }
            .onChanged { drag in
                let way: CGFloat = drag.translation.width
                island.pull(
                    to: geometry.isLeft ? way : -way,
                    at: drag.time.timeIntervalSinceReferenceDate
                )
            }
            .onEnded { drag in island.release(at: drag.time.timeIntervalSinceReferenceDate) }
    }
}
