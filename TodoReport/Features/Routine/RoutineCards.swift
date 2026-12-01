import SwiftUI

/// 루틴 카드가 보여 줄 상태
enum RoutineCardState {
    /// 무료: 흐린 예시 + Pro 안내
    case locked
    /// Pro인데 루틴이 없음
    case empty
    case ready([RoutineStat])
}

// MARK: - 공통 모양

/// 루틴 하루 동그라미 (지킴 = 포인트 컬러 / 못 지킴 = 빈 원 / 쉬는 날 = 작은 점 / 할 날 아님 = 회색 / 오늘·미래 = 점선)
struct RoutineDayMark: View {
    let status: RoutineDayStatus
    let size: CGFloat

    var body: some View {
        ZStack {
            switch status {
            case .kept:
                Circle().fill(ReportColorStore.shared.color(.routine))
            case .missed:
                Circle().strokeBorder(Color(.systemGray3), lineWidth: max(1.2, size * 0.08))
            case .rest:
                Circle().fill(Color(.systemGray3)).frame(width: size * 0.28, height: size * 0.28)
            case .pending, .upcoming:
                Circle().strokeBorder(Color(.systemGray3), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            case .off:
                Circle().fill(Color(.systemGray6))
            }
        }
        .frame(width: size, height: size)
    }
}

/// 카드 아래 범례 한 줄
struct RoutineLegend: View {
    var body: some View {
        HStack(spacing: 12) {
            // 「지킨 날」 탭 → 루틴 색 고르기 (주간·월간 같은 색)
            ReportColorButton(kind: .routine) {
                item(.kept, "지킨 날")
                    .frame(minHeight: 28)
            }
            Group {
                item(.missed, "못 지킨 날")
                item(.rest, "쉬는 날")
                item(.off, "할 날 아님")
            }
            .accessibilityHidden(true)
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
    }

    private func item(_ status: RoutineDayStatus, _ title: LocalizedStringKey) -> some View {
        HStack(spacing: 4) {
            RoutineDayMark(status: status, size: 9)
            Text(title)
        }
    }
}

/// 무료·루틴 없음 안내
private struct RoutineCardNotice: View {
    let state: RoutineCardState
    let onUpgrade: () -> Void

    var body: some View {
        switch state {
        case .locked:
            VStack(alignment: .leading, spacing: 10) {
                // 흐린 예시 두 줄 (실제 「이번 주 루틴」과 같은 배치: 요일 줄 · 이름 · 동그라미 · 지킨 날 수)
                VStack(spacing: 10) {
                    exampleHeader
                    exampleRow(name: String(localized: "운동"), pattern: [1, 1, 2, 1, 1, 1, 0])
                    exampleRow(name: String(localized: "독서"), pattern: [1, 2, 1, 1, 0, 3, 3])
                }
                .opacity(0.35)
                .accessibilityHidden(true)
                ProLockedHint(text: "반복 할 일을 루틴으로 기록하면 여기서 볼 수 있어요", action: onUpgrade)
            }
        case .empty:
            // 다른 리포트 카드 빈 안내와 같은 모양 (subheadline · 가운데 · 위아래 8)
            Text("반복 할 일에서 「루틴으로 기록」을 켜면 여기에 모여")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 8)
        case .ready:
            EmptyView()
        }
    }

    /// 한 주 시작 요일부터 (월 화 수 … 또는 일 월 화 …)
    private var exampleWeekdays: [String] {
        let calendar = AppCalendar.localized
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let start = calendar.firstWeekday - 1
        return Array(symbols[start...] + symbols[..<start])
    }

    private var exampleHeader: some View {
        HStack(spacing: 6) {
            Color.clear.frame(width: WeeklyRoutineCard.nameWidth, height: 1)
            ForEach(Array(exampleWeekdays.enumerated()), id: \.offset) { _, symbol in
                Text(symbol)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
            }
            Color.clear.frame(width: 36, height: 1)
        }
    }

    /// 1 지킴 / 2 못 지킴 / 3 할 날 아님 / 0 오늘(아직) — 예시 그림용
    private func exampleRow(name: String, pattern: [Int]) -> some View {
        let marks: [RoutineDayStatus] = pattern.map { value in
            switch value {
            case 1: .kept
            case 2: .missed
            case 3: .off
            default: .pending
            }
        }
        let kept = marks.filter { $0 == .kept }.count
        let counted = marks.filter { $0 == .kept || $0 == .missed }.count
        return HStack(spacing: 6) {
            Text(name)
                .font(.subheadline)
                .lineLimit(1)
                .frame(width: WeeklyRoutineCard.nameWidth, alignment: .leading)
            ForEach(Array(marks.enumerated()), id: \.offset) { _, mark in
                RoutineDayMark(status: mark, size: WeeklyRoutineCard.markSize)
                    .frame(maxWidth: .infinity)
            }
            Text(verbatim: "\(kept)/\(counted)")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
    }
}

// MARK: - 주간 「이번 주 루틴」

/// 루틴 이름(세로) × 요일(가로). 오른쪽에 「지킨 날/할 날」, 아래 한 줄 발견
struct WeeklyRoutineCard: View {
    let state: RoutineCardState
    let onUpgrade: () -> Void

    static let nameWidth: CGFloat = 104
    static let markSize: CGFloat = 16
    private var today: Date { Calendar.current.startOfDay(for: .now) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("이번 주 루틴")
                .font(.subheadline.bold())  // 다른 리포트 카드 제목과 같게
            if case .ready(let stats) = state {
                grid(stats)
                RoutineLegend()
                if let note = Self.note(for: stats) {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(Color.primary.opacity(0.8))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.tertiarySystemFill).opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            } else {
                RoutineCardNotice(state: state, onUpgrade: onUpgrade)
            }
        }
        .padding(16)
        .reportCard()
    }

    private func grid(_ stats: [RoutineStat]) -> some View {
        let days = stats.first?.days.map(\.date) ?? []
        return VStack(spacing: 10) {
            HStack(spacing: 6) {
                Color.clear.frame(width: Self.nameWidth, height: 1)
                ForEach(days, id: \.self) { day in
                    Text(day, format: .dateTime.weekday(.narrow))
                        .font(.caption.weight(day == today ? .bold : .regular))
                        .foregroundStyle(day == today ? Color.primary : Color.secondary)
                        .frame(maxWidth: .infinity)
                }
                Color.clear.frame(width: 36, height: 1)
            }
            .accessibilityHidden(true)
            ForEach(stats) { stat in
                HStack(spacing: 6) {
                    // 카테고리별 완료율의 카테고리 이름과 같은 모양 (subheadline 보통 굵기)
                    Text(stat.title)
                        .font(.subheadline)
                        .lineLimit(1)
                        .frame(width: Self.nameWidth, alignment: .leading)
                    ForEach(stat.days) { day in
                        RoutineDayMark(status: day.status, size: Self.markSize)
                            .frame(maxWidth: .infinity)
                    }
                    Text(verbatim: "\(stat.keptCount)/\(stat.countedDays)")
                        .font(.caption.monospacedDigit())  // 카테고리별 완료율 「5/34개」와 같은 크기
                        .foregroundStyle(.secondary)
                        .frame(width: 36, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(stat.title))
                .accessibilityValue(Text("\(stat.countedDays)일 중 \(stat.keptCount)일 지킴"))
            }
        }
    }

    /// 한 줄 발견: 다 지킨 루틴 → 칭찬 / 2번 이상 빠진 루틴 → 응원·제안 / 없으면 숨김 (문장은 여러 개 중 하나)
    static func note(for stats: [RoutineStat]) -> String? {
        let weekSeed = stats.first?.days.first.map { "\(Int($0.date.timeIntervalSince1970))" } ?? ""
        if let perfect = stats.first(where: { $0.countedDays >= 3 && $0.keptCount == $0.countedDays }) {
            return RoutineNotePicker.pick([
                String(localized: "「\(perfect.title)」 이번 주 다 지켰어!"),
                String(localized: "「\(perfect.title)」 한 번도 안 빠졌어. 대단해!"),
                String(localized: "이번 주 「\(perfect.title)」 완벽! 이 리듬 그대로 가자."),
            ], seed: perfect.id + weekSeed)
        }
        let missed = stats
            .map { ($0, $0.days.filter { $0.status == .missed }.count) }
            .filter { $0.1 >= 2 }
            .max { $0.1 < $1.1 }
        if let (stat, count) = missed {
            return RoutineNotePicker.pick([
                String(localized: "「\(stat.title)」는 이번 주 \(count)번 빠졌어. 다음 주엔 하루만 더 해 보자"),
                String(localized: "「\(stat.title)」 이번 주는 쉽지 않았지? 다음 주에 다시 시작하면 돼."),
                String(localized: "「\(stat.title)」 \(count)번 놓쳤지만 괜찮아. 한 번 한 것도 쌓이고 있어."),
            ], seed: stat.id + weekSeed)
        }
        return nil
    }
}

// MARK: - 월간 「나의 루틴」

/// 루틴마다 한 줄 요약(이름·규칙·지킨/할 날·점 한 달치·연속). 줄을 누르면 아래에 그 루틴 달력이 펼쳐짐
struct MonthlyRoutineCard: View {
    let state: RoutineCardState
    let onUpgrade: () -> Void

    @State private var selectedId: String?

    private var today: Date { Calendar.current.startOfDay(for: .now) }
    private var accent: Color { AppTheme.shared.accent }
    /// 지킨 날 칸 색 (사용자가 고른 루틴 색, 없으면 포인트 컬러)
    private var routineColor: Color { ReportColorStore.shared.color(.routine) }
    /// 연속 기록은 이만큼부터 보여 줌
    private static let minStreakToShow = 3
    /// 펼친 달력 날짜 원 지름
    private static let calendarCellSize: CGFloat = 30

    /// 펼친 달력을 감싸는 달력 모양 상자
    private enum CalendarBox {
        static let cornerRadius: CGFloat = 14
        static let lineWidth: CGFloat = 1
        static let lineColor = Color(.systemGray4)
        static let headerPadding: CGFloat = 8
        static let gridPadding: CGFloat = 8
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .firstTextBaseline) {
                Text("나의 루틴")
                    .font(.subheadline.bold())
                Spacer()
                if case .ready = state {
                    Text("누르면 달력이 펼쳐져")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            if case .ready(let stats) = state {
                VStack(spacing: 4) {
                    ForEach(Array(stats.enumerated()), id: \.element.id) { index, stat in
                        row(stat)
                        // 누른 줄 바로 아래에 달력 (루틴이 많아도 멀리 내려가지 않게)
                        if selectedId == stat.id {
                            expanded(stats, index: index)
                                .padding(.horizontal, 4)
                                .padding(.bottom, 8)
                                .transition(.opacity.combined(with: .move(edge: .top)))
                        }
                    }
                }
                RoutineLegend()
            } else {
                RoutineCardNotice(state: state, onUpgrade: onUpgrade)
            }
        }
        .padding(16)
        .reportCard()
        .sensoryFeedback(.selection, trigger: selectedId)
    }

    // MARK: 한 줄

    private func row(_ stat: RoutineStat) -> some View {
        let isSelected = selectedId == stat.id
        return Button {
            withAnimation(.snappy) { selectedId = isSelected ? nil : stat.id }
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    // 펼친 줄 = 이름 굵게 + 오른쪽 화살표가 위로 (바탕색은 점이 안 보여서 안 씀)
                    Text(stat.title)
                        .font(.subheadline.weight(isSelected ? .bold : .regular))
                        .lineLimit(1)
                    Text(stat.ruleText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer(minLength: 8)
                    Text("\(stat.keptCount)/\(stat.countedDays)일")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(isSelected ? 180 : 0))
                }
                HStack(spacing: 2) {
                    ForEach(stat.days) { day in
                        FlexibleRoutineDot(status: day.status)
                    }
                }
                if stat.currentStreak >= Self.minStreakToShow {
                    Text("지금 \(stat.currentStreak)일 연속 중")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(accent)
                }
            }
            .padding(10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(stat.title))
        .accessibilityValue(Text("\(stat.countedDays)일 중 \(stat.keptCount)일 지킴"))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: 펼친 달력

    private func expanded(_ stats: [RoutineStat], index: Int) -> some View {
        let stat = stats[index]
        let calendar = AppCalendar.localized
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let start = calendar.firstWeekday - 1
        let weekdays = Array(symbols[start...] + symbols[..<start])
        let leading: Int = {
            guard let first = stat.days.first?.date else { return 0 }
            return (calendar.component(.weekday, from: first) - calendar.firstWeekday + 7) % 7
        }()
        let columns = Array(repeating: GridItem(.flexible(), spacing: 6), count: 7)

        return VStack(spacing: 10) {
            // 달력 모양 상자: 테두리 + 요일 줄 아래 가로선
            VStack(spacing: 0) {
                HStack(spacing: 6) {
                    ForEach(Array(weekdays.enumerated()), id: \.offset) { _, symbol in
                        Text(symbol).font(.caption).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                    }
                }
                .padding(.vertical, CalendarBox.headerPadding)
                .padding(.horizontal, CalendarBox.gridPadding)
                .accessibilityHidden(true)

                Rectangle()
                    .fill(CalendarBox.lineColor)
                    .frame(height: CalendarBox.lineWidth)

                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(0..<leading, id: \.self) { _ in Color.clear.frame(height: Self.calendarCellSize) }
                    ForEach(stat.days) { day in
                        calendarCell(day)
                    }
                }
                .padding(CalendarBox.gridPadding)
            }
            .overlay {
                RoundedRectangle(cornerRadius: CalendarBox.cornerRadius, style: .continuous)
                    .strokeBorder(CalendarBox.lineColor, lineWidth: CalendarBox.lineWidth)
            }

            if let note = Self.note(for: stat) {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(Color.primary.opacity(0.8))
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.tertiarySystemFill).opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
        .id(stat.id)
        .contentShape(Rectangle())
        // 달력 위를 옆으로 쓸면 이전·다음 루틴 (세로 스크롤은 막지 않게 함께 인식, 확실히 옆으로 쓸 때만)
        .simultaneousGesture(
            DragGesture(minimumDistance: 30)
                .onEnded { value in
                    let dx = value.translation.width
                    guard abs(dx) > 60, abs(dx) > abs(value.translation.height) * 2 else { return }
                    step(stats, from: index, by: dx < 0 ? 1 : -1)
                }
        )
        .accessibilityAction(named: Text("이전 루틴")) { step(stats, from: index, by: -1) }
        .accessibilityAction(named: Text("다음 루틴")) { step(stats, from: index, by: 1) }
    }

    private func calendarCell(_ day: RoutineDay) -> some View {
        let number = Calendar.current.component(.day, from: day.date)
        let shape = Circle()
        return Text(verbatim: "\(number)")
            .font(.footnote.weight(day.date == today ? .heavy : .semibold))
            .foregroundStyle(cellNumberColor(day.status))
            .frame(width: Self.calendarCellSize, height: Self.calendarCellSize)
            .background {
                switch day.status {
                case .kept: shape.fill(routineColor)
                case .missed: shape.strokeBorder(Color(.systemGray3), lineWidth: 1.5)
                case .rest: shape.fill(Color(.systemGray6))
                case .pending, .upcoming: shape.strokeBorder(Color(.systemGray3), style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                case .off: Color.clear
                }
            }
            .overlay(alignment: .bottom) {
                if day.date == today {
                    Circle().fill(Color.primary).frame(width: 4, height: 4).offset(y: 5)
                }
            }
            .frame(maxWidth: .infinity)
            .accessibilityHidden(true)
    }

    private func cellNumberColor(_ status: RoutineDayStatus) -> Color {
        switch status {
        case .kept: return Color(hex: ReportColorStore.shared.hex(.routine)).readableForeground
        case .missed: return .primary
        case .rest, .pending, .upcoming: return .secondary
        case .off: return Color(.tertiaryLabel)
        }
    }

    private func step(_ stats: [RoutineStat], from index: Int, by offset: Int) {
        let next = (index + offset + stats.count) % stats.count
        withAnimation(.snappy) { selectedId = stats[next].id }
    }

    /// 한 줄 발견 (문장은 여러 개 중 루틴·달마다 하나씩 골라 매번 같지 않게)
    /// 거의 다 지킴 → 칭찬 / 절반도 못 지킴 → 응원 / 자주 빠진 요일 → 그 요일 / 그 밖 → 쌓인 날
    static func note(for stat: RoutineStat) -> String? {
        let seed = stat.id + (stat.days.first.map { "\(Int($0.date.timeIntervalSince1970))" } ?? "")
        if stat.countedDays >= 5, stat.keptRate >= 0.9 {
            return RoutineNotePicker.pick([
                String(localized: "거의 다 지켰어! 이번 달 정말 꾸준했어."),
                String(localized: "이 정도면 이미 습관이야. 멋지다!"),
                String(localized: "한 달 내내 거의 빠짐없이! 스스로 칭찬해 줘."),
                String(localized: "꾸준함이 눈에 보여. 이대로만 가자!"),
            ], seed: seed)
        }
        if stat.countedDays >= 3, stat.keptRate < 0.5 {
            return RoutineNotePicker.encouragement(seed: seed)
        }
        let calendar = Calendar.current
        let missedByWeekday = Dictionary(grouping: stat.days.filter { $0.status == .missed }) {
            calendar.component(.weekday, from: $0.date)
        }
        if let worst = missedByWeekday.max(by: { $0.value.count < $1.value.count }), worst.value.count >= 2,
           let sample = worst.value.first?.date {
            let weekday = sample.formatted(.dateTime.weekday(.wide))
            return RoutineNotePicker.pick([
                String(localized: "\(weekday)에 자주 빠졌어. 그날은 조금 가볍게 해 볼까?"),
                String(localized: "\(weekday)만 되면 놓치기 쉬웠어. 그날은 시간을 미리 정해 두자."),
                String(localized: "\(weekday)이 고비였어. 그날만 넘기면 훨씬 수월할 거야."),
            ], seed: seed)
        }
        if stat.keptCount > 0 {
            return RoutineNotePicker.pick([
                String(localized: "지킨 날 \(stat.keptCount)일, 차곡차곡 쌓이고 있어."),
                String(localized: "벌써 \(stat.keptCount)일이나 해냈어. 그 걸음들이 모여 습관이 돼."),
                String(localized: "\(stat.keptCount)일 지켰어. 조금씩 리듬이 생기고 있어."),
            ], seed: seed)
        }
        if stat.countedDays > 0 {
            return RoutineNotePicker.encouragement(seed: seed)
        }
        return nil
    }
}

/// 루틴 한 줄 문장 고르기. 같은 루틴·같은 기간이면 항상 같은 문장 (화면을 다시 그려도 안 바뀜),
/// 루틴이나 기간이 바뀌면 다른 문장
enum RoutineNotePicker {
    static func pick(_ options: [String], seed: String) -> String {
        guard !options.isEmpty else { return "" }
        // Swift hashValue는 실행마다 달라져서 직접 셈
        let value = seed.unicodeScalars.reduce(0) { ($0 &* 31 &+ Int($1.value)) & 0x7fffffff }
        return options[value % options.count]
    }

    /// 잘 못 지켰을 때 응원
    static func encouragement(seed: String) -> String {
        pick([
            String(localized: "쉽지 않았지? 다음엔 딱 하루만 더 해 보자."),
            String(localized: "괜찮아, 다시 시작하면 돼. 오늘 한 번이면 충분해."),
            String(localized: "바쁜 때였나 봐. 목표를 조금 작게 바꿔 보는 건 어때?"),
            String(localized: "완벽하지 않아도 돼. 한 번 한 것도 분명 쌓이고 있어."),
            String(localized: "멈춘 게 아니라 잠깐 쉰 거야. 천천히 다시 해 보자."),
        ], seed: seed)
    }
}

/// 줄 폭에 맞춰 크기가 정해지는 루틴 점 (월간 한 줄 30칸)
private struct FlexibleRoutineDot: View {
    let status: RoutineDayStatus

    var body: some View {
        GeometryReader { geo in
            RoutineDayMark(status: status, size: min(geo.size.width, geo.size.height))
                .frame(width: geo.size.width, height: geo.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .frame(maxWidth: .infinity)
    }
}
