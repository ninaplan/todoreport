import SwiftUI

/// 월간 「이달의 ○○」 달력 (A안). 완료율 = 날마다 고리(기본), 별점 = 칸 색(포인트 컬러 5단계).
/// 날짜를 누르면 아래에 그날 별점·완료율·집중 시간(Pro)과 하루 리뷰 첫 줄
struct MoodCalendarCard: View {
    enum Mode: Hashable { case mood, completion }

    let days: [MonthDayRecord]
    let showsFocus: Bool
    let onOpenDay: (Date) -> Void

    @Environment(\.colorScheme) private var colorScheme
    @State private var mode: Mode = .completion
    @State private var selectedDay: Date?
    @State private var focusMinutes = 0

    private var calendar: Calendar { AppCalendar.localized }
    private var today: Date { Calendar.current.startOfDay(for: .now) }
    private var ratingStyle: RatingStyle { .current }
    private var ratingName: String { RatingLabel.title(RatingLabel.current) }
    /// 칸 색 = 포인트 컬러 (별점 아이콘 색이 아니라 앱 색으로 통일, 니나 결정 2026-11-28)
    /// 별점 칸·완료율 고리 색: 사용자가 고른 리포트 색 (없으면 포인트 컬러)
    private var moodColor: Color { ReportColorStore.shared.color(.mood) }
    private var completionColor: Color { ReportColorStore.shared.color(.completion) }

    /// 칸 크기 (2026-11-28 44 → 32: 달력이 화면을 너무 차지해서)
    private static let cellHeight: CGFloat = 38
    private static let moodSize: CGFloat = 36
    private static let cellCorner: CGFloat = 10
    private static let ringSize: CGFloat = 34
    private static let ringWidth: CGFloat = 3.5
    /// 오른쪽 아래 완료율 색 고르기 고리
    private static let legendRingSize: CGFloat = 14
    private static let legendRingWidth: CGFloat = 3
    private static let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

    init(days: [MonthDayRecord], showsFocus: Bool, onOpenDay: @escaping (Date) -> Void) {
        self.days = days
        self.showsFocus = showsFocus
        self.onOpenDay = onOpenDay
        // 이번 달이면 오늘을 먼저 보여 줌
        let today = Calendar.current.startOfDay(for: .now)
        _selectedDay = State(initialValue: days.contains { $0.date == today } ? today : nil)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            weekdayRow
            ZStack {
                LazyVGrid(columns: Self.columns, spacing: 8) {
                    ForEach(0..<leadingBlanks, id: \.self) { _ in
                        Color.clear.frame(height: Self.cellHeight)
                    }
                    ForEach(days) { day in
                        dayCell(day)
                    }
                }
                // 보기가 바뀌면 옆으로 밀려 들어옴 (완료율은 왼쪽, 별점은 오른쪽)
                .id(mode)
                .transition(.push(from: mode == .mood ? .trailing : .leading))
            }
            .clipped()
            .animation(.snappy(duration: 0.3), value: mode)
            // 달력 위를 옆으로 쓸면 완료율 ↔ 별점. 위아래 스크롤을 막지 않게 함께 인식,
            // 확실히 옆으로 쓸었을 때만 (가로 60pt 이상, 세로의 2배 이상)
            .simultaneousGesture(
                DragGesture(minimumDistance: 30)
                    .onEnded { value in
                        let dx = value.translation.width
                        let dy = value.translation.height
                        guard abs(dx) > 60, abs(dx) > abs(dy) * 2 else { return }
                        if dx < 0, mode == .completion { mode = .mood }
                        if dx > 0, mode == .mood { mode = .completion }
                    }
            )
            .sensoryFeedback(.selection, trigger: mode)
            legend
            Divider()
            detail
        }
        .padding(16)
        .reportCard()
        .sensoryFeedback(.selection, trigger: selectedDay)
        .task(id: selectedDay) {
            guard showsFocus, let selectedDay else { focusMinutes = 0; return }
            focusMinutes = TimeBlockService.shared.completedMinutes(on: selectedDay)
        }
    }

    // MARK: - 위쪽

    private var header: some View {
        HStack {
            Text("한 달 한눈에 보기")
                .font(.subheadline.bold())  // 다른 리포트 카드 제목과 같게
            Spacer()
            Picker("보기", selection: $mode) {
                Text("완료율").tag(Mode.completion)
                Text(ratingName).tag(Mode.mood)
            }
            .pickerStyle(.segmented)
            .fixedSize()
        }
    }

    private var weekdayRow: some View {
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let start = calendar.firstWeekday - 1
        let ordered = Array(symbols[start...] + symbols[..<start])
        return HStack(spacing: 6) {
            ForEach(Array(ordered.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }

    private var leadingBlanks: Int {
        guard let first = days.first?.date else { return 0 }
        let weekday = calendar.component(.weekday, from: first)
        return (weekday - calendar.firstWeekday + 7) % 7
    }

    // MARK: - 칸

    private func dayCell(_ day: MonthDayRecord) -> some View {
        let isFuture = day.date > today
        let isToday = day.date == today
        let isSelected = selectedDay == day.date
        let number = calendar.component(.day, from: day.date)

        return Button {
            selectedDay = isSelected ? nil : day.date
        } label: {
            ZStack {
                switch mode {
                case .mood:
                    moodBackground(day, isFuture: isFuture)
                case .completion:
                    completionRing(day, isFuture: isFuture, isSelected: isSelected)
                }
                Text(verbatim: "\(number)")
                    .font(.footnote.weight(isToday ? .heavy : .semibold))
                    .foregroundStyle(numberColor(day, isFuture: isFuture))
                    // 선택: 별점 보기 = 숫자 아래 흰 밑줄 / 완료율 보기 = 고리 안 연한 채움 (니나 결정 2026-11-29)
                    .overlay(alignment: .bottom) {
                        if isSelected, mode == .mood {
                            Capsule()
                                .fill(numberColor(day, isFuture: isFuture))
                                .frame(width: 14, height: 2.5)
                                .offset(y: 4)
                        }
                    }
            }
            .frame(width: Self.cellHeight, height: Self.cellHeight)
            .frame(maxWidth: .infinity)
            // 오늘 = 숫자 아래 작은 점 (예전 검은 테두리는 선택 테두리와 겹쳐 지저분했음)
            .overlay(alignment: .bottom) {
                if isToday {
                    Circle()
                        .fill(Color.primary)
                        .frame(width: 4, height: 4)
                        .offset(y: 5)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(day.date, format: .dateTime.month().day()))
        .accessibilityValue(accessibilityValue(day, isFuture: isFuture))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    @ViewBuilder
    private func moodBackground(_ day: MonthDayRecord, isFuture: Bool) -> some View {
        let shape = RoundedRectangle(cornerRadius: Self.cellCorner, style: .continuous)
        Group {
            if isFuture {
                shape.strokeBorder(Color(.systemGray3), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
            } else if day.rating > 0 {
                shape.fill(moodFill(day.rating))
            } else {
                shape.fill(Color(.systemGray6))
            }
        }
        .frame(width: Self.moodSize, height: Self.moodSize)
    }

    /// 별점 1~5 → 포인트 컬러를 흰색(다크 모드는 검정)과 섞은 단계 색. 5 = 포인트 컬러 그대로.
    /// 투명도 대신 섞기: 단계가 또렷하고 흰 숫자가 올라가도 1단계가 너무 옅지 않게 (2026-11-29)
    private func moodFill(_ rating: Int) -> Color {
        // 1단계를 더 옅게, 단계 사이를 더 벌림 (2026-11-29). 5단계 = 완료율 고리와 같은 포인트 컬러
        let amounts: [Double] = [1, 0.7, 0.5, 0.32, 0.15, 0]
        let amount = amounts[min(max(rating, 0), 5)]
        return moodColor.mix(with: colorScheme == .dark ? .black : .white, by: amount)
    }

    private func completionRing(_ day: MonthDayRecord, isFuture: Bool, isSelected: Bool) -> some View {
        ZStack {
            if isSelected {
                Circle()
                    .fill(Color(.systemGray5))
            }
            Circle()
                .strokeBorder(
                    isFuture ? Color(.systemGray3) : Color(.systemGray5),
                    style: StrokeStyle(lineWidth: Self.ringWidth, dash: isFuture ? [2, 2.5] : [])
                )
            if !isFuture, day.total > 0, day.completed > 0 {
                Circle()
                    .inset(by: Self.ringWidth / 2)
                    .trim(from: 0, to: day.completionRate)
                    .stroke(completionColor, style: StrokeStyle(lineWidth: Self.ringWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .frame(width: Self.ringSize, height: Self.ringSize)
    }

    private func numberColor(_ day: MonthDayRecord, isFuture: Bool) -> Color {
        if isFuture { return .secondary }
        if mode == .mood, day.rating > 0 { return .white }  // 별점 칸 숫자는 모두 흰색 (니나 결정)
        if mode == .mood { return .secondary }
        return .primary
    }

    private func accessibilityValue(_ day: MonthDayRecord, isFuture: Bool) -> Text {
        if isFuture { return Text("아직 오지 않은 날") }
        return Text(verbatim: summaryText(day))
    }

    // MARK: - 아래

    @ViewBuilder
    private var legend: some View {
        switch mode {
        case .mood:
            HStack {
                Spacer()
                // 탭 → 별점 칸 색 고르기
                ReportColorButton(kind: .mood) {
                    HStack(spacing: 4) {
                        Text(verbatim: "1")
                        ForEach(1...5, id: \.self) { level in
                            RoundedRectangle(cornerRadius: 3, style: .continuous)
                                .fill(moodFill(level))
                                .frame(width: 12, height: 12)
                        }
                        Text(verbatim: "5")
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 28)
                }
            }
        case .completion:
            HStack {
                Spacer()
                // 탭 → 완료율 고리 색 고르기 (예전 「고리가 다 찬 날」 문구 자리)
                ReportColorButton(kind: .completion) {
                    Circle()
                        .strokeBorder(completionColor, lineWidth: Self.legendRingWidth)
                        .frame(width: Self.legendRingSize, height: Self.legendRingSize)
                        .frame(minWidth: 28, minHeight: 28)
                }
            }
        }
    }

    @ViewBuilder
    private var detail: some View {
        if let selectedDay, let day = days.first(where: { $0.date == selectedDay }) {
            VStack(alignment: .leading, spacing: 6) {
                Text(day.date, format: .dateTime.month().day().weekday(.abbreviated))
                    .font(.subheadline.weight(.bold))
                if day.date > today {
                    Text("아직 오지 않은 날")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    detailLine(day)
                    if let review = day.reviewFirstLine {
                        Text(review)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Button {
                        onOpenDay(day.date)
                    } label: {
                        Text("그날 할 일 보기 ›")
                            .font(.footnote.weight(.semibold))
                    }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            Text("날짜를 누르면 그날 기록이 보여")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    /// 「⭐⭐⭐⭐ · 완료율 80% · 집중 3h 50m」 한 줄
    private func detailLine(_ day: MonthDayRecord) -> some View {
        HStack(spacing: 6) {
            if day.rating > 0 {
                HStack(spacing: 1) {
                    ForEach(0..<day.rating, id: \.self) { _ in
                        RatingSymbol(style: ratingStyle, filled: true, size: 14)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "\(ratingName) \(day.rating)"))
            } else {
                Text("\(ratingName) 없음")
            }
            Text(verbatim: "·").foregroundStyle(.tertiary)
            Text(completionText(day))
            if showsFocus {
                Text(verbatim: "·").foregroundStyle(.tertiary)
                Text("집중 \(focusMinutes > 0 ? Self.durationText(focusMinutes) : "–")")
            }
        }
        .font(.subheadline)
        .foregroundStyle(Color.primary.opacity(0.8))
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }

    private func completionText(_ day: MonthDayRecord) -> String {
        guard day.total > 0 else { return String(localized: "할 일 없음") }
        let percent = day.completionRate.formatted(.percent.precision(.fractionLength(0)))
        return String(localized: "완료율 \(percent)")
    }

    private func summaryText(_ day: MonthDayRecord) -> String {
        let rating = day.rating > 0 ? "\(ratingName) \(day.rating)" : String(localized: "\(ratingName) 없음")
        return "\(rating), \(completionText(day))"
    }

    private static func durationText(_ minutes: Int) -> String {
        let hours = minutes / 60
        let rest = minutes % 60
        if hours == 0 { return "\(rest)m" }
        if rest == 0 { return "\(hours)h" }
        return "\(hours)h \(rest)m"
    }
}
