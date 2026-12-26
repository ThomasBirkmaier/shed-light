import PracticeCore
import SwiftUI

/// A menu that floats over the practice screen, so that the notes stay in sight.
struct MenuPanel: View {
    /// The opacity of the color that keeps the words of a menu readable over the notes.
    private static let groundOpacity: Double = 0.85
    /// The opacity of the shade over the screen behind the menu of an upright iPhone.
    private static let shadeOpacity: Double = 0.5
    /// The size at which a menu appears and disappears, as a share of its full size.
    private static let closedScale: CGFloat = 0.96
    /// The size of a button in the head of a menu.
    private static let buttonSize: CGFloat = 40

    /// The state of the app.
    let app: AppModel
    /// What the drummer practices.
    let model: PracticeModel
    /// The menu.
    let menu: PracticeMenu
    /// Opens another menu, or closes this one.
    let open: (PracticeMenu?) -> Void

    /// The measurement of the delay, or nothing until its menu opens.
    @State private var sync: SyncModel?
    /// Tells whether the iPhone lies on its side.
    @Environment(\.verticalSizeClass)
    private var verticalSizeClass: UserInterfaceSizeClass?

    /// Tells whether the iPhone lies on its side.
    private var isWide: Bool { verticalSizeClass == .compact }

    var body: some View {
        // Below the buttons of an iPhone on its side, and near the thumb on an upright one.
        ZStack(alignment: isWide ? .topTrailing : .bottom) {
            // An upright menu covers the controls, so the rest of the screen steps back.
            Color.stage
                .opacity(isWide ? 0 : Self.shadeOpacity)
                .ignoresSafeArea()
                .contentShape(.rect)
                .onTapGesture(perform: close)
                .accessibilityHidden(true)
            panel
                .onChange(of: menu, initial: true) {
                    sync = menu == .sync ? app.makeSync() : nil
                }
        }
        .transition(
            OpacityTransition()
                .combined(with: ScaleTransition(Self.closedScale, anchor: isWide ? .topTrailing : .bottom))
        )
    }

    /// The menu itself.
    private var panel: some View {
        VStack(alignment: .leading, spacing: 0) {
            head
            // A menu is as high as its content, and scrolls only if the screen is too low for it.
            ViewThatFits(in: .vertical) {
                paddedContent
                ScrollView { paddedContent }
                    .modifier(ScrollFade())
            }
        }
        .frame(maxWidth: Theme.menuWidth)
        .background {
            // A touch between two controls belongs to the menu and must not close it.
            Color.clear
                .contentShape(.rect)
                .onTapGesture {
                    // The menu stays as it is.
                }
                .accessibilityHidden(true)
        }
        .glassEffect(
            .regular.tint(.panel.opacity(Self.groundOpacity)),
            in: .rect(cornerRadius: Theme.menuRadius)
        )
        .padding(Theme.spacing)
        // Without an element of its own, the menu would hand the trait on to each group of controls in it.
        .accessibilityElement(children: .contain)
        .accessibilityLabel(menu.rawValue)
        .accessibilityAddTraits(.isModal)
    }

    /// The title and the buttons at the top.
    private var head: some View {
        HStack(spacing: Theme.smallSpacing) {
            Text(menu.rawValue)
                .font(.narrow(Theme.TextSize.title, weight: .heavy))
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            headButton(
                model.session.isPlaying ? "Stop" : "Play",
                symbol: model.session.isPlaying ? "stop.fill" : "play.fill"
            ) {
                model.send(.togglePlayback)
            }
            headButton("Close", symbol: "xmark", action: close)
        }
        .padding(.leading, Theme.menuPadding)
        .padding([.top, .trailing], Theme.spacing)
    }

    /// What the menu offers, with the space around it.
    private var paddedContent: some View {
        content
            .padding(.horizontal, Theme.menuPadding)
            .padding(.bottom, Theme.menuPadding)
    }

    /// What the menu offers.
    @ViewBuilder private var content: some View {
        switch menu {
        case .loop:
            LoopMenu(model: model)

        case .more:
            ViewMenu(app: app, model: model) { open(.sync) }

        case .places:
            PlacesMenu(model: model, close: close)

        case .sound:
            SoundMenu(app: app, model: model)

        case .sync:
            if let sync: SyncModel {
                SyncMenu(sync: sync)
            }
        }
    }

    /// Closes the menu.
    private func close() {
        open(nil)
    }

    /// A button in the head of the menu.
    private func headButton(_ title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(title, systemImage: symbol, action: action)
            .labelStyle(.iconOnly)
            .foregroundStyle(.mutedInk)
            .frame(width: Self.buttonSize, height: Self.buttonSize)
            .contentShape(.rect)
            .buttonStyle(.plain)
    }
}
