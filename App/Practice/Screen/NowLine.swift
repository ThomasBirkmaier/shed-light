import SwiftUI

/// The line that says what plays and what follows; a count-in or a notice takes its place.
struct NowLine: View {
    /// The time in seconds in which a notice stays.
    private static let noticeTime: Double = 1.1

    /// How much the words shrink where they have little room.
    private static let smallestScale: CGFloat = 0.7

    /// What the drummer practices.
    let model: PracticeModel

    /// The words for the state of practicing.
    private var wording: PracticeWording { PracticeWording(session: model.session) }

    var body: some View {
        ZStack {
            if let notice: Notice = model.notice {
                NoticeView(notice: notice)
            } else if let countIn: CountIn = model.countIn {
                CountInView(countIn: countIn)
            } else {
                place
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: Theme.touchSize)
        .task(id: model.noticeCount) {
            let number: Int = model.noticeCount
            try? await Task.sleep(for: .seconds(Self.noticeTime))
            model.dismissNotice(number: number)
        }
    }

    /// The section that plays at the left and the next one at the right.
    private var place: some View {
        HStack(spacing: Theme.spacing) {
            Text(wording.sectionName)
                .font(.narrow(Theme.TextSize.title, weight: .heavy))
            Text(wording.barInSection)
                .font(.narrow(Theme.TextSize.detail, weight: .semibold))
                .foregroundStyle(.mutedInk)
            Spacer(minLength: Theme.margin)
            Text(wording.timeToNextSection)
                .font(.narrow(Theme.TextSize.detail, weight: .semibold))
                .foregroundStyle(.mutedInk)
            Text(wording.nextSectionName)
                .font(.narrow(Theme.TextSize.title, weight: .heavy))
        }
        .lineLimit(1)
        .minimumScaleFactor(Self.smallestScale)
        .accessibilityElement(children: .combine)
    }
}
