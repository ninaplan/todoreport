import Foundation
import SwiftData

/// 내보내기 이미지 두 종류의 내용 (규칙 기반 문장). 기획: 프로젝트 문서 report-export-plan.md
/// - 한 장 하이라이트(무료): 큰 한 줄 · 고리(월간 달력 / 주간 요일) · 요약 문장(월간) 또는 카테고리 막대(주간) · 한 줄 리뷰
/// - 요약 리포트(Pro): 큰 한 줄 · 다짐 · 숫자 타일 · 루틴(항상) · 항목 줄 · 한 줄 리뷰 · 다음 달·주엔
struct ReportSummary {
    enum Kind { case weekly, monthly }

    struct Ring: Identifiable {
        let id: Date
        /// 월간 = 날짜 숫자, 주간 = 요일
        let label: String
        let rate: Double
        let hasTodos: Bool
        let isFuture: Bool
        let isToday: Bool
        let isBest: Bool
    }

    struct CategoryBar: Identifiable {
        let id: String
        let name: String
        let colorHex: String
        let rate: Double
    }

    struct Tile: Identifiable {
        let label: String
        let value: String
        var id: String { label }
    }

    struct RoutineRow: Identifiable {
        let id: String
        let title: String
        let marks: [RoutineDayStatus]
        let keptText: String
    }

    struct Line: Identifiable {
        let label: String
        let text: String
        var id: String { label }
    }

    let kind: Kind
    /// 「2026년 11월」 / 「2026년 11월 4주」
    let periodText: String
    /// 진행 중이면 「11월 29일 기준」
    let progressNote: String?

    // 하이라이트
    let basicHeadline: String
    /// 월간 요약 문장 (1~2줄)
    let basicSentences: [String]
    let rings: [Ring]
    /// 첫 칸 앞 빈칸 (월간 달력, 한 주 시작 요일 기준)
    let ringLeadingBlanks: Int
    let weekdaySymbols: [String]
    /// 주간 하이라이트 카테고리 막대 (최대 3)
    let topCategories: [CategoryBar]

    // 요약 리포트
    let fullHeadline: String
    let pledge: String?
    let tiles: [Tile]
    /// 주간: 루틴 × 요일 표 (최대 4줄)
    let routineRows: [RoutineRow]
    /// 월간: 루틴 문장 줄 (최대 2줄)
    let routineLines: [String]
    /// 「외 2개 · 전체 26/31일」
    let routineMoreText: String?
    let hasRoutines: Bool
    /// 우선순위 순 (공간이 모자라면 뒤에서부터 뺌)
    let lines: [Line]
    let nextLabel: String
    let nextText: String
}

enum ReportSummaryBuilder {
    private static let maxRoutineRows = 5

    // MARK: - 월간

    static func monthly(
        report: MonthlyReportData,
        periodText: String,
        routines: [RoutineStat],
        pattern: MonthlyPattern?,
        focusMinutes: Int,
        plannerId: String?
    ) -> ReportSummary {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let ratingName = RatingLabel.title(RatingLabel.current)
        let achievements = report.achievements
        let pastDays = report.days.filter { $0.date <= today }

        let recordedDays = pastDays.filter { $0.completed > 0 || $0.rating > 0 }.count
        let previousRecorded = previousMonthRecordedDays(before: report.period.start, plannerId: plannerId)
        let moreDays = previousRecorded > 0 ? recordedDays - previousRecorded : 0
        let bestDayText = achievements.bestDay.map { $0.date.formatted(.dateTime.month().day()) }

        // 하이라이트 큰 한 줄: 끝낸 수 + 가장 빛난 날
        let basicHeadline: String
        if let bestDayText {
            basicHeadline = String(localized: "\(achievements.doneCount)개를 끝낸 한 달.\n\(bestDayText)이 가장 빛났어!")
        } else if achievements.doneCount > 0 {
            basicHeadline = String(localized: "할 일 \(achievements.doneCount)개를 끝냈어.\n차곡차곡 쌓이는 중!")
        } else {
            basicHeadline = String(localized: "숨 고르는 달이었어.\n다음 달에 다시 해 보자!")
        }
        // 요약 리포트 큰 한 줄: 좋아진 것 먼저
        let fullHeadline = moreDays > 0
            ? String(localized: "지난달보다 \(moreDays)일 더 기록했어.\n꾸준함이 자라고 있어!")
            : basicHeadline

        var sentences: [String] = []
        if recordedDays > 0 {
            sentences.append(moreDays > 0
                ? String(localized: "\(recordedDays)일을 기록했고, 지난달보다 \(moreDays)일 더 꾸준했어.")
                : String(localized: "\(recordedDays)일을 기록했어."))
        }
        let topCategories = topCategoryBars(report.categoryStats)
        if let top = topCategories.first {
            sentences.append(String(localized: "가장 많이 한 카테고리는 「\(top.name)」, 완료율 \(percent(top.rate))였어."))
        }

        let rings = report.days.map { day in
            ReportSummary.Ring(
                id: day.date,
                label: "\(calendar.component(.day, from: day.date))",
                rate: day.completionRate,
                hasTodos: day.total > 0,
                isFuture: day.date > today,
                isToday: day.date == today,
                isBest: day.date == achievements.bestDay?.date
            )
        }

        let parts = calendar.dateComponents([.year, .month], from: report.period.start)
        let pledge = MonthlyPledgeService.shared.pledgeText(plannerId: plannerId, year: parts.year ?? 0, month: parts.month ?? 0)

        var tiles = [
            ReportSummary.Tile(label: String(localized: "완료율"), value: percent(report.completionRate)),
            ReportSummary.Tile(label: String(localized: "끝낸 할 일"), value: String(localized: "\(achievements.doneCount)개")),
            ReportSummary.Tile(label: String(localized: "기록한 날"), value: String(localized: "\(recordedDays)일")),
        ]
        if achievements.doneCount == 0, focusMinutes > 0 {
            tiles[1] = .init(label: String(localized: "집중"), value: TimeUsageCard.hoursText(focusMinutes))
        }

        // 루틴: 가장 잘 지킨 것 한 줄 + 나머지(만든 순) 한 줄
        let counted = routines.filter { $0.countedDays > 0 }
        var routineLines: [String] = []
        var routineMore: String?
        if let best = counted.max(by: { ($0.keptRate, $0.keptCount) < ($1.keptRate, $1.keptCount) }) {
            var first = String(localized: "\(best.title) \(best.keptCount)/\(best.countedDays)일")
            if best.currentStreak >= 3 { first += String(localized: " · 지금 \(best.currentStreak)일 연속") }
            routineLines.append(first)
            let others = counted.filter { $0.id != best.id }
            let shown = others.prefix(2).map { "\($0.title) \($0.keptCount)/\($0.countedDays)" }
            if !shown.isEmpty { routineLines.append(shown.joined(separator: " · ")) }
            if others.count > 2 { routineMore = String(localized: "외 \(others.count - 2)개") }
        }

        var lines: [ReportSummary.Line] = []
        if !topCategories.isEmpty {
            lines.append(.init(label: String(localized: "카테고리"),
                               text: topCategories.map { "\($0.name) \(percent($0.rate))" }.joined(separator: " · ")))
        }
        let rated = pastDays.filter { $0.rating > 0 }
        if !rated.isEmpty {
            let average = Double(rated.reduce(0) { $0 + $1.rating }) / Double(rated.count)
            lines.append(.init(label: ratingName,
                               text: String(localized: "평균 \(average.formatted(.number.precision(.fractionLength(1)))) · 4점 이상 \(rated.filter { $0.rating >= 4 }.count)일")))
        }
        if focusMinutes > 0 {
            var text = TimeUsageCard.hoursText(focusMinutes)
            if let hour = pattern?.topFocusHour {
                text += String(localized: " · \(MonthlyPatternCard.hourText(hour))~\(MonthlyPatternCard.hourText(hour + 2))가 최고")
            }
            lines.append(.init(label: String(localized: "집중"), text: text))
        }
        if let pattern, let best = pattern.bestWeekday {
            var text = String(localized: "\(MonthlyPatternCard.weekdayName(best))이 1등")
            if pattern.bestStreakMonths >= 2 { text += String(localized: " · \(pattern.bestStreakMonths)개월째") }
            lines.append(.init(label: String(localized: "패턴"), text: text))
        }
        if let finally = achievements.finallyDone.first {
            lines.append(.init(label: String(localized: "드디어"),
                               text: String(localized: "\(finally.title) · \(finally.postponeCount)번 미루다 끝냄")))
        }

        // 다음 달 제안: 위에서부터 먼저 맞는 것 하나 (기록·완료율이 낮으면 그것부터)
        let next: String
        if !pastDays.isEmpty, Double(recordedDays) < Double(pastDays.count) / 3 {
            next = String(localized: "기록하는 날을 조금만 늘려 보자")
        } else if report.completionRate < 0.5 {
            if let rest = pattern?.restWeekday {
                next = String(localized: "\(MonthlyPatternCard.weekdayName(rest))엔 할 일을 조금 가볍게 잡아 보자")
            } else {
                next = String(localized: "할 일을 조금 줄이고 다 끝내 보자")
            }
        } else if let weak = weakestRoutine(routines) {
            next = String(localized: "「\(weak.title)」 하루만 더 해 보자")
        } else if let hour = pattern?.topFocusHour {
            next = String(localized: "어려운 일은 \(MonthlyPatternCard.hourText(hour))에 블록으로 잡아 보자")
        } else if report.completionRate >= 0.8 || achievements.bestDay == nil {
            next = String(localized: "이 리듬 그대로 가 보자")
        } else {
            next = String(localized: "가장 빛난 날처럼 한 번 더 해 보자")
        }

        let localized = AppCalendar.localized
        return ReportSummary(
            kind: .monthly,
            periodText: periodText,
            progressNote: progressNote(periodEnd: report.period.end, today: today),
            basicHeadline: basicHeadline,
            basicSentences: sentences,
            rings: rings,
            ringLeadingBlanks: report.days.first.map { (localized.component(.weekday, from: $0.date) - localized.firstWeekday + 7) % 7 } ?? 0,
            weekdaySymbols: orderedWeekdaySymbols(),
            topCategories: topCategories,
            fullHeadline: fullHeadline,
            pledge: pledge,
            tiles: tiles,
            routineRows: [],
            routineLines: routineLines,
            routineMoreText: routineMore,
            hasRoutines: !counted.isEmpty,
            lines: lines,
            nextLabel: String(localized: "다음 달엔"),
            nextText: next
        )
    }

    // MARK: - 주간

    static func weekly(report: WeeklyReportData, routines: [RoutineStat], focusMinutes: Int) -> ReportSummary {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let ratingName = RatingLabel.title(RatingLabel.current)

        var rings: [ReportSummary.Ring] = []
        for (index, day) in report.dailyCompletionRates.enumerated() {
            guard let date = calendar.date(byAdding: .day, value: index, to: calendar.startOfDay(for: report.period.start)) else { continue }
            let hasTodos = report.todos.contains { calendar.isDate($0.date, inSameDayAs: date) }
            rings.append(.init(id: date, label: day.weekday, rate: day.rate, hasTodos: hasTodos,
                               isFuture: date > today, isToday: date == today, isBest: false))
        }
        // 가장 빛난 요일: 할 일 있는 날 중 완료율 최고 (같으면 많이 끝낸 날)
        let bestDate = rings.filter { $0.hasTodos && !$0.isFuture && $0.rate > 0 }.max { a, b in
            if a.rate != b.rate { return a.rate < b.rate }
            return completedCount(report.todos, on: a.id) < completedCount(report.todos, on: b.id)
        }?.id
        rings = rings.map { .init(id: $0.id, label: $0.label, rate: $0.rate, hasTodos: $0.hasTodos,
                                  isFuture: $0.isFuture, isToday: $0.isToday, isBest: $0.id == bestDate) }

        let doneCount = report.todos.filter(\.isCompleted).count
        let headline: String
        if report.todos.isEmpty {
            headline = String(localized: "숨 고르는 한 주였어.\n다음 주에 다시 해 보자!")
        } else if let bestDate {
            headline = String(localized: "이번 주 할 일 \(percent(report.completionRate))를 끝냈어.\n\(bestDate.formatted(.dateTime.weekday(.wide)))이 가장 빛났어!")
        } else {
            headline = String(localized: "이번 주 할 일 \(percent(report.completionRate))를 끝냈어.")
        }

        let topCategories = topCategoryBars(report.categoryStats)
        let recordedDays = rings.filter { !$0.isFuture && completedCount(report.todos, on: $0.id) > 0 }.count
        let tiles = [
            ReportSummary.Tile(label: String(localized: "완료율"), value: percent(report.completionRate)),
            ReportSummary.Tile(label: String(localized: "끝낸 할 일"), value: String(localized: "\(doneCount)개")),
            focusMinutes > 0
                ? ReportSummary.Tile(label: String(localized: "집중"), value: TimeUsageCard.hoursText(focusMinutes))
                : ReportSummary.Tile(label: String(localized: "기록한 날"), value: String(localized: "\(recordedDays)일")),
        ]

        let counted = routines.filter { $0.days.contains { $0.status != .off } }
        let rows = counted.prefix(maxRoutineRows).map {
            ReportSummary.RoutineRow(id: $0.id, title: $0.title, marks: $0.days.map(\.status),
                                     keptText: "\($0.keptCount)/\($0.countedDays)")
        }
        var more: String?
        if counted.count > maxRoutineRows {
            let kept = counted.reduce(0) { $0 + $1.keptCount }
            let total = counted.reduce(0) { $0 + $1.countedDays }
            more = String(localized: "외 \(counted.count - maxRoutineRows)개 · 전체 \(kept)/\(total)일")
        }

        var lines: [ReportSummary.Line] = []
        if !topCategories.isEmpty {
            lines.append(.init(label: String(localized: "카테고리"),
                               text: topCategories.map { "\($0.name) \(percent($0.rate))" }.joined(separator: " · ")))
        }
        if report.averageRating > 0 {
            lines.append(.init(label: ratingName,
                               text: String(localized: "평균 \(report.averageRating.formatted(.number.precision(.fractionLength(1))))")))
        }

        // 다음 주 제안: 위에서부터 먼저 맞는 것 하나 (할 일·완료율이 낮으면 그것부터)
        let next: String
        if report.todos.isEmpty {
            next = String(localized: "할 일 1개부터 가볍게 시작해 보자")
        } else if report.completionRate < 0.5 {
            next = String(localized: "할 일을 조금 줄이고 다 끝내 보자")
        } else if let weak = weakestRoutine(routines, minMissed: 1) {
            next = String(localized: "「\(weak.title)」 하루만 더 해 보자")
        } else if report.completionRate >= 0.8 || bestDate == nil {
            next = String(localized: "이 리듬 그대로 가 보자")
        } else if let bestDate {
            next = String(localized: "\(bestDate.formatted(.dateTime.weekday(.wide)))처럼 하루 더 해 보자")
        } else {
            next = String(localized: "이 리듬 그대로 가 보자")
        }

        return ReportSummary(
            kind: .weekly,
            periodText: weekLabel(start: report.period.start),
            progressNote: progressNote(periodEnd: report.period.end, today: today),
            basicHeadline: headline,
            basicSentences: [],
            rings: rings,
            ringLeadingBlanks: 0,
            weekdaySymbols: [],
            topCategories: topCategories,
            fullHeadline: headline,
            pledge: nil,
            tiles: tiles,
            routineRows: Array(rows),
            routineLines: [],
            routineMoreText: more,
            hasRoutines: !counted.isEmpty,
            lines: lines,
            nextLabel: String(localized: "다음 주엔"),
            nextText: next
        )
    }

    // MARK: - 공통

    private static func percent(_ value: Double) -> String {
        value.formatted(.percent.precision(.fractionLength(0)))
    }

    private static func completedCount(_ todos: [ReportTodoEntry], on day: Date) -> Int {
        todos.filter { $0.isCompleted && Calendar.current.isDate($0.date, inSameDayAs: day) }.count
    }

    /// 많이 끝낸 카테고리 3개 (기록 있는 것만)
    private static func topCategoryBars(_ stats: [CategoryStat]) -> [ReportSummary.CategoryBar] {
        stats
            .filter(\.hasRecords)
            .sorted { ($0.completed, $0.rate) > ($1.completed, $1.rate) }
            .prefix(3)
            .map { .init(id: $0.name, name: $0.name, colorHex: $0.colorHex, rate: $0.rate) }
    }

    private static func orderedWeekdaySymbols() -> [String] {
        let calendar = AppCalendar.localized
        let symbols = calendar.veryShortStandaloneWeekdaySymbols
        let start = calendar.firstWeekday - 1
        return Array(symbols[start...] + symbols[..<start])
    }

    private static func progressNote(periodEnd: Date, today: Date) -> String? {
        guard today < periodEnd else { return nil }
        return String(localized: "\(today.formatted(.dateTime.month().day())) 기준")
    }

    /// 「2026년 11월 4주」: 주의 가운데 날이 속한 달 기준, 그 달에 4일 이상 걸친 주부터 1주 (ISO 방식)
    private static func weekLabel(start: Date) -> String {
        var calendar = AppCalendar.localized
        calendar.minimumDaysInFirstWeek = 4
        let middle = calendar.date(byAdding: .day, value: 3, to: calendar.startOfDay(for: start)) ?? start
        let week = calendar.component(.weekOfMonth, from: middle)
        let month = middle.formatted(.dateTime.year().month(.abbreviated))
        return String(localized: "\(month) \(week)주")
    }

    private static func weakestRoutine(_ routines: [RoutineStat], minMissed: Int = 2) -> RoutineStat? {
        routines
            .map { ($0, $0.days.filter { $0.status == .missed }.count) }
            .filter { $0.1 >= minMissed }
            .max { $0.1 < $1.1 }?.0
    }

    /// 지난달 기록한 날 수 (할 일을 하나라도 끝냈거나 별점을 매긴 날)
    private static func previousMonthRecordedDays(before monthStart: Date, plannerId: String?) -> Int {
        let calendar = Calendar.current
        guard let start = calendar.date(byAdding: .month, value: -1, to: monthStart) else { return 0 }
        let end = monthStart
        let context = PersistenceController.shared.context
        let distantPast = Date.distantPast
        let todoDescriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate { $0.isCompleted && ($0.date ?? distantPast) >= start && ($0.date ?? distantPast) < end }
        )
        let todos = ((try? context.fetch(todoDescriptor)) ?? []).filter { plannerId == nil || $0.plannerId == plannerId || $0.plannerId == nil }
        let reportDescriptor = FetchDescriptor<DailyReportItem>(predicate: #Predicate { $0.date >= start && $0.date < end })
        let reports = ((try? context.fetch(reportDescriptor)) ?? []).filter {
            $0.endDate == nil && (plannerId == nil || $0.plannerId == plannerId) && ($0.dayRatingRaw?.contains("⭐") ?? false)
        }
        var days = Set<Date>()
        todos.forEach { if let date = $0.date { days.insert(calendar.startOfDay(for: date)) } }
        reports.forEach { days.insert(calendar.startOfDay(for: $0.date)) }
        return days.count
    }
}
