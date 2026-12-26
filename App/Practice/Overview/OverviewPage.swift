import Notation
import UIKit

/// The page of the overview: the bars of the song, the names of the lines, the mark and the line that plays.
final class OverviewPage: UIView {
    /// The measures of the page in points unless a comment says otherwise.
    private enum Metrics {
        /// The width of the line at the time that plays, and how far it reaches beyond the bar.
        static let playheadWidth: CGFloat = 2.5
        static let playheadOverhang: CGFloat = 2
        /// The opacity of the light on the bar that plays.
        static let playedBarOpacity: CGFloat = 0.22
        /// The size of the numbers above all lines, and the height of their place.
        static let rulerSize: CGFloat = 14
        static let rulerHeight: CGFloat = 18
        /// The smallest space between two numbers above the lines.
        static let rulerSpace: CGFloat = 34
        /// The number of bars between two numbers above the lines.
        static let rulerStep: Int = 4
    }

    /// The grips beside the marked bars.
    let grips: SelectionGrips = .init()

    /// The bars of the song.
    private var bars: [BarTile] = []
    /// The names of the lines and the numbers of the bars.
    private var labels: [UIView] = []
    /// The light on the bar that plays.
    private let playedBarLayer: CALayer = .init()
    /// The line at the time that plays.
    private let playheadLayer: CALayer = .init()

    /// Creates an empty page.
    init() {
        super.init(frame: .zero)
        playedBarLayer.backgroundColor =
            UIColor(resource: .ink).withAlphaComponent(Metrics.playedBarOpacity).cgColor
        playheadLayer.backgroundColor = UIColor(resource: .ink).cgColor
        for layer: CALayer in [playedBarLayer, playheadLayer, grips.layer] {
            layer.zPosition = 1
            self.layer.addSublayer(layer)
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        nil
    }

    /// Creates the bars of a song.
    func makeBars(for content: OverviewContent) {
        let thumbnails: [BarThumbnail] = BarThumbnail.all(
            of: content.picture.measures,
            score: content.picture.score,
            fills: content.picture.fills
        )
        for bar: BarTile in bars {
            bar.layer.removeFromSuperlayer()
        }
        bars = content.sections.flatMap { section in
            section.bars.map { index in
                let bar: BarTile = .init()
                bar.setContent(
                    thumbnails[index],
                    number: index - section.bars.lowerBound + 1,
                    color: section.groove?.color ?? .grooveGray
                )
                layer.addSublayer(bar.layer)
                return bar
            }
        }
    }

    /// Gives every bar its place.
    func placeBars(on map: SongMap) {
        for (bar, box): (BarTile, Box) in zip(bars, map.bars) {
            bar.setPlace(box)
        }
    }

    /// Lets the page come to its place from a distance, with the motion of the bars that change their size.
    ///
    /// The page scrolls at once while its bars still move, so without this the bars would first jump.
    func slide(from distance: CGFloat) {
        let motion: CABasicAnimation = .init(keyPath: "transform.translation.y")
        motion.fromValue = distance
        motion.toValue = 0
        layer.add(motion, forKey: "slide")
    }

    /// Writes the names of the sections and the numbers of the bars.
    func makeLabels(for content: OverviewContent, on map: SongMap) {
        for label: UIView in labels {
            label.removeFromSuperview()
        }
        labels = map.lines.map { line in
            let height: CGFloat = map.bars[line.bars.lowerBound].height
            let count: Int = content.sections[line.section].bars.count
            let label: LineLabel = .init(
                name: line.offset == 0 ? content.sections[line.section].name : nil,
                number: map.hasRuler ? count : line.offset + 1,
                height: height
            )
            label.frame = CGRect(x: 0, y: line.y, width: map.margin, height: height)
            return label
        }
        if map.hasRuler {
            labels += rulerLabels(on: map)
        }
        for label: UIView in labels {
            addSubview(label)
        }
    }

    /// Shows which bars are marked.
    func showSelection(_ selection: ClosedRange<Int>?, on map: SongMap?) {
        for (index, bar): (Int, BarTile) in bars.enumerated() {
            bar.setMarked(selection?.contains(index) == true, hasMark: selection != nil)
        }
        // Beside marked bars, the light would look like a second mark.
        playedBarLayer.isHidden = selection != nil
        grips.setBars(
            selection.flatMap { bars in map?.bars[bars.lowerBound] },
            selection.flatMap { bars in map?.bars[bars.upperBound] }
        )
    }

    /// Draws the bars in a stretch of the page and gives back the memory of all others.
    func drawPictures(in stretch: ClosedRange<CGFloat>) {
        for bar: BarTile in bars {
            if stretch.overlaps(bar.layer.frame.minY...bar.layer.frame.maxY) {
                bar.drawIfNeeded(scale: traitCollection.displayScale)
            } else {
                bar.dropPicture()
            }
        }
    }

    /// Shows how much of a bar has played.
    func showPlayedPart(_ part: CGFloat, of bar: CGRect) {
        playedBarLayer.frame = bar
        playheadLayer.frame = CGRect(
            x: bar.minX + part * bar.width - Metrics.playheadWidth.half,
            y: bar.minY - Metrics.playheadOverhang,
            width: Metrics.playheadWidth,
            height: bar.height + Metrics.playheadOverhang + Metrics.playheadOverhang
        )
    }

    /// Writes the numbers of the bars above all lines.
    private func rulerLabels(on map: SongMap) -> [UIView] {
        let width: CGFloat = map.bars.first?.width ?? 0
        let isTight: Bool = width * CGFloat(Metrics.rulerStep) < Metrics.rulerSpace
        let step: Int = isTight ? Metrics.rulerStep + Metrics.rulerStep : Metrics.rulerStep
        let longest: Int = map.lines.map(\.bars.count).max() ?? 0
        return stride(from: 0, to: longest, by: step).map { index in
            let label: UILabel = .init()
            label.text = String(index + 1)
            label.font = .compressed(size: Metrics.rulerSize, weight: .semibold)
            label.textColor = UIColor(resource: .mutedInk)
            label.frame = CGRect(
                x: map.margin + CGFloat(index) * width,
                y: 0,
                width: Metrics.rulerSpace,
                height: Metrics.rulerHeight
            )
            return label
        }
    }
}
