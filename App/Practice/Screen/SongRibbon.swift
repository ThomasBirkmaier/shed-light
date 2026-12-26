import PracticeCore
import SwiftUI

/// The song line: every section with its fills, the loop and the place that plays.
///
/// A tap goes to a section, a finger that moves along the line looks for a bar.
struct SongRibbon: View {
    /// The height of the sections.
    private static let height: CGFloat = 22
    /// The space above the sections that holds the line of the loop.
    private static let headroom: CGFloat = 5
    /// The height of the lines for the loop and for the fills.
    private static let lineHeight: CGFloat = 3
    /// The width of the line at the place that plays.
    private static let placeWidth: CGFloat = 2
    /// How far a finger moves before it looks for a bar.
    private static let scrubDistance: CGFloat = 8

    /// What the drummer practices.
    let model: PracticeModel

    /// The bar under the finger, or nothing if no finger moves along the line.
    @State private var scrubbedBar: Int?

    /// The song.
    private var song: Song { model.session.song }

    var body: some View {
        GeometryReader { geometry in
            let map: RibbonMap = .init(song: song, width: geometry.size.width)
            ZStack(alignment: .topLeading) {
                ForEach(song.sections, id: \.index) { section in
                    RibbonSection(
                        section: section,
                        name: PracticeWording(session: model.session).name(of: section),
                        fills: map.fills(in: section),
                        isPlaying: section.index == model.playedSectionIndex
                    ) { choose(section) }
                    .frame(width: map.width(of: section), height: Self.height)
                    .offset(x: map.x(of: section.range.lowerBound), y: Self.headroom)
                }
                if model.session.stage != .song {
                    loopLine(on: map)
                }
                Rectangle()
                    .fill(.ink)
                    .frame(width: Self.placeWidth, height: Self.height + Self.headroom)
                    .offset(x: map.x(of: shownPosition), y: Self.headroom.half)
                    .allowsHitTesting(false)
            }
            // A finger that moves along the line must not choose the section where it started, too.
            .highPriorityGesture(scrub(on: map))
        }
        .frame(height: Self.height + Self.headroom)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Song")
    }

    /// The place under the finger, or the one that plays.
    private var shownPosition: Position {
        scrubbedBar.map { bar in song.practiceBars[bar].range.lowerBound } ?? model.position
    }

    /// The line above the bars of the loop.
    private func loopLine(on map: RibbonMap) -> some View {
        let loop: PositionRange = model.session.loop
        let start: CGFloat = map.x(of: loop.lowerBound)
        return Capsule()
            .fill(.ink)
            .frame(width: max(map.x(of: loop.upperBound) - start, Theme.spacing), height: Self.lineHeight)
            .offset(x: start)
            .allowsHitTesting(false)
    }

    /// Looks for a bar while a finger moves along the line.
    private func scrub(on map: RibbonMap) -> some Gesture {
        DragGesture(minimumDistance: Self.scrubDistance)
            .onChanged { drag in
                let bar: Int = map.barIndex(at: drag.location.x)
                if bar != scrubbedBar {
                    scrubbedBar = bar
                    model.show(PracticeWording(session: model.session).notice(forBar: bar))
                }
            }
            .onEnded { _ in
                if let scrubbedBar: Int {
                    let place: Position = song.practiceBars[scrubbedBar].range.lowerBound
                    let isWholeSong: Bool = model.session.stage == .song
                    model.send(isWholeSong ? .goTo(place) : .selectSection(song.sectionIndex(at: place)))
                }
                scrubbedBar = nil
            }
    }

    /// Goes to a section.
    private func choose(_ section: PracticeCore.Section) {
        model.send(.selectSection(section.index))
    }
}
