import SwiftUI

/// 월간 「나의 패턴」: 요일 · 별점 높은/낮은 날 · 집중 시간대(Pro). 기록이 적은 칸은 숨김
struct MonthlyPatternCard: View {
    let pattern: MonthlyPattern?
    /// 집중 시간대를 볼 수 있는지 (Pro)
    let showsFocus: Bool
    /// 무료 사용자에게 「Pro ›」 한 줄
    let showsFocusUpsell: Bool
    let onUpgrade: () -> Void

    private var accent: Color { AppTheme.shared.accent }
    private var ratingName: String { RatingLabel.title(RatingLabel.current) }
    /// 「높은 날 / 낮은 날」 앞 이름: 「별점」 / 「기분 지수」
    private var ratingIndexName: String { RatingLabel.indexTitle(RatingLabel.current) }

    private var sections: [AnyView] {
        guard let pattern else { return [] }
        var views: [AnyView] = []
        if pattern.hasWeekday { views.append(AnyView(weekdaySection(pattern))) }
        if pattern.hasMood { views.append(AnyView(moodSection(pattern))) }
        if showsFocus, pattern.hasFocus { views.append(AnyView(focusSection(pattern))) }
        return views
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("나의 패턴")
                .font(.subheadline.bold())

            let views = sections
            if views.isEmpty {
                Text("기록이 쌓이면 나의 패턴을 찾아 줄게")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .center)
                    .padding(.vertical, 8)
            } else {
                ForEach(Array(views.enumerated()), id: \.offset) { index, view in
                    if index > 0 { Divider() }
                    view
                }
            }

            if showsFocusUpsell {
                ProLockedHint(text: "타임블록을 쓰면 집중이 잘 되는 시간대도 알려 드려요", action: onUpgrade)
            }
        }
        .padding(16)
        .reportCard()
    }

    // MARK: - 요일

    private func weekdaySection(_ pattern: MonthlyPattern) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel("요일")
            Text(weekdaySentence(pattern))
                .font(.subheadline.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
            if pattern.bestStreakMonths >= 2, let best = pattern.bestWeekday {
                Text("\(pattern.bestStreakMonths)개월째 \(Self.weekdayName(best))이 1등이야 · 기록 \(pattern.recordMonths)개월 기준")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(accent)
            }
            // 다이어리 주간 칸: 요일 + 완료율 숫자 + 별점 아이콘, 1등 칸 숫자엔 형광펜
            HStack(spacing: 0) {
                ForEach(Array(pattern.weekdays.enumerated()), id: \.element.id) { index, day in
                    if index > 0 {
                        Rectangle()
                            .fill(WeekBox.innerLineColor)
                            .frame(width: WeekBox.lineWidth)
                    }
                    weekdayColumn(day, isBest: day.weekday == pattern.bestWeekday)
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .overlay {
                RoundedRectangle(cornerRadius: WeekBox.cornerRadius, style: .continuous)
                    .strokeBorder(WeekBox.outerLineColor, lineWidth: WeekBox.lineWidth)
            }
            .accessibilityHidden(true)
            HStack(spacing: 4) {
                RatingSymbol(style: .current, filled: true, size: 12)
                Text("\(ratingName)(진할수록 높음)")
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
        }
    }

    /// 요일 주간 칸 모양 (숫자만 바꾸면 됨)
    private enum WeekBox {
        static let cornerRadius: CGFloat = 12
        static let lineWidth: CGFloat = 1
        static let outerLineColor = Color(.systemGray4)
        static let innerLineColor = Color(.systemGray5)
        static let verticalPadding: CGFloat = 8
        /// 1등 숫자 아래 형광펜 색·두께(글자 높이 대비)
        static let highlighterColor = Color.yellow.opacity(0.45)
        static let highlighterRatio: CGFloat = 0.5
    }

    private func weekdayColumn(_ day: WeekdayPattern, isBest: Bool) -> some View {
        VStack(spacing: 5) {
            Text(verbatim: Self.shortWeekdayName(day.weekday))
                .font(.caption.weight(isBest ? .bold : .regular))
                .foregroundStyle(isBest ? Color.primary : Color.secondary)
            Group {
                if day.total == 0 {
                    Text(verbatim: "–")
                        .foregroundStyle(.tertiary)
                } else {
                    Text(day.rate.formatted(.percent.precision(.fractionLength(0))))
                        .foregroundStyle(isBest ? Color.primary : Color.primary.opacity(0.75))
                }
            }
            .font(.footnote.weight(isBest ? .bold : .regular).monospacedDigit())
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .padding(.horizontal, 2)
            .background(alignment: .bottom) {
                if isBest && day.total > 0 {
                    GeometryReader { geo in
                        Rectangle()
                            .fill(WeekBox.highlighterColor)
                            .frame(height: geo.size.height * WeekBox.highlighterRatio)
                            .frame(maxHeight: .infinity, alignment: .bottom)
                    }
                }
            }
            // 사용자가 고른 별점 아이콘. 평균 별점이 높을수록 진하게, 기록 없으면 빈 모양(회색)
            RatingSymbol(style: .current, filled: day.averageRating > 0, size: 13)
                .opacity(day.averageRating > 0 ? Self.ratingOpacity(day.averageRating) : 1)
        }
        .padding(.vertical, WeekBox.verticalPadding)
        .frame(maxWidth: .infinity)
    }

    private func weekdaySentence(_ pattern: MonthlyPattern) -> String {
        guard let best = pattern.bestWeekday else { return "" }
        let bestName = Self.weekdayName(best)
        if let rest = pattern.restWeekday {
            return String(localized: "\(bestName)이 제일 잘 되는 날이야. \(Self.weekdayName(rest))은 쉬어 가는 날!")
        }
        return String(localized: "\(bestName)이 제일 잘 되는 날이야.")
    }

    // MARK: - 별점 높은/낮은 날

    private func moodSection(_ pattern: MonthlyPattern) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionLabel(LocalizedStringKey("\(ratingIndexName) 높은 날"))
            if !pattern.highMoodTodos.isEmpty {
                Text("\(ratingIndexName) 높은 날엔 이런 걸 자주 했어")
                    .font(.subheadline.weight(.medium))
                ChipFlow(spacing: 6) {
                    ForEach(pattern.highMoodTodos, id: \.self) { title in
                        Text(title)
                            .font(.footnote.weight(.semibold))
                            .lineLimit(1)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 5)
                            .background(accent.opacity(0.12), in: Capsule())
                    }
                }
            }
            if let load = pattern.lowMoodLoad {
                Text("\(ratingIndexName) 낮은 날엔 할 일을 평소보다 많이 잡았어 (\(load.low)개 vs \(load.usual)개). 바쁜 날엔 조금 덜어 내 보자.")
                    .font(.footnote)
                    .foregroundStyle(Color.primary.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    // MARK: - 집중 시간대

    private func focusSection(_ pattern: MonthlyPattern) -> some View {
        let maxMinutes = max(pattern.focusByHour.max() ?? 1, 1)
        let top = pattern.topFocusHour ?? MonthlyPatternService.focusFirstHour
        return VStack(alignment: .leading, spacing: 10) {
            sectionLabel("집중 시간대")
            Text("\(Self.hourText(top))~\(Self.hourText(top + 2))에 제일 잘 집중했어.")
                .font(.subheadline.weight(.medium))
            HStack(alignment: .bottom, spacing: 2) {
                ForEach(Array(pattern.focusByHour.enumerated()), id: \.offset) { index, minutes in
                    let hour = MonthlyPatternService.focusFirstHour + index
                    let isTop = hour == top || hour == top + 1
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(minutes == 0 ? Color(.systemGray5) : (isTop ? accent : accent.opacity(0.35)))
                        .frame(height: minutes == 0 ? 3 : max(4, 48 * Double(minutes) / Double(maxMinutes)))
                        .frame(maxWidth: .infinity)
                }
            }
            .frame(height: 48, alignment: .bottom)
            .accessibilityHidden(true)
            HStack {
                ForEach([6, 12, 18, 24], id: \.self) { hour in
                    Text(verbatim: "\(hour)")
                    if hour != 24 { Spacer() }
                }
            }
            .font(.caption2)
            .foregroundStyle(.secondary)
            .accessibilityHidden(true)
            Text("다음 달엔 어려운 일을 \(Self.hourText(top))에 블록으로 잡아 보자!")
                .font(.footnote)
                .foregroundStyle(Color.primary.opacity(0.8))
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.tertiarySystemFill).opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
    }

    // MARK: - 공통

    private func sectionLabel(_ title: LocalizedStringKey) -> some View {
        Text(title)
            .font(.caption.weight(.bold))
            .foregroundStyle(.secondary)
    }

    /// 평균 별점 1~5 → 아이콘 진하기 (1 = 옅게, 5 = 그대로)
    static func ratingOpacity(_ average: Double) -> Double {
        0.2 + 0.8 * (min(max(average, 1), 5) - 1) / 4
    }

    /// 「수요일」 (지역 설정)
    static func weekdayName(_ weekday: Int) -> String {
        let symbols = Calendar.current.weekdaySymbols
        return symbols[(weekday - 1 + symbols.count) % symbols.count]
    }

    static func shortWeekdayName(_ weekday: Int) -> String {
        let symbols = Calendar.current.veryShortStandaloneWeekdaySymbols
        return symbols[(weekday - 1 + symbols.count) % symbols.count]
    }

    /// 「오전 9시」 / 「9 AM」 (24시는 밤 12시)
    static func hourText(_ hour: Int) -> String {
        let date = Calendar.current.date(bySettingHour: hour % 24, minute: 0, second: 0, of: .now) ?? .now
        return date.formatted(.dateTime.hour())
    }
}

/// 칩을 줄 바꿈하며 늘어놓기
private struct ChipFlow: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? .infinity
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0, maxX: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > 0, x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            x += size.width + spacing
            maxX = max(maxX, x - spacing)
            rowHeight = max(rowHeight, size.height)
        }
        return CGSize(width: min(maxX, width), height: y + rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            subview.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}
