import Foundation
import SwiftData

/// 요일 한 칸
struct WeekdayPattern: Identifiable {
    /// Calendar weekday (1 = 일 … 7 = 토)
    let weekday: Int
    let completed: Int
    let total: Int
    /// 그 요일 평균 별점 (0 = 기록 없음)
    let averageRating: Double

    var id: Int { weekday }
    var rate: Double { total == 0 ? 0 : Double(completed) / Double(total) }
}

/// 월간 「나의 패턴」 결과
struct MonthlyPattern {
    /// 한 주 시작 요일 순서 (할 일 없는 요일도 포함)
    let weekdays: [WeekdayPattern]
    let bestWeekday: Int?
    let restWeekday: Int?
    /// 같은 요일이 몇 달째 1등인지 (이번 달 포함, 2 이상일 때만 의미)
    let bestStreakMonths: Int
    /// 요일 비교에 쓴 기록 달 수 (이번 달 포함)
    let recordMonths: Int

    /// 별점 높은 날 자주 끝낸 할 일 (최대 5)
    let highMoodTodos: [String]
    /// 별점 낮은 날 평균 할 일 수 vs 다른 날 (차이가 클 때만)
    let lowMoodLoad: (low: Int, usual: Int)?

    /// 6~23시 시간대별 집중(완료한 타임블록) 분. 인덱스 0 = 6시
    let focusByHour: [Int]
    /// 가장 많이 집중한 2시간 시작 시각 (기록이 적으면 nil)
    let topFocusHour: Int?

    var hasWeekday: Bool { bestWeekday != nil }
    var hasMood: Bool { !highMoodTodos.isEmpty || lowMoodLoad != nil }
    var hasFocus: Bool { topFocusHour != nil }
}

/// 월별 요약 저장 내용 (MonthlyInsightSnapshot.payload, JSON)
private struct PatternSnapshotPayload: Codable {
    var bestWeekday: Int?
    var weekdayRates: [Double]
    var topFocusHour: Int?
}

/// 월간 「나의 패턴」 계산. 규칙 기반(AI 없음), 기기 데이터만 읽고 지난 달 요약만 저장한다
final class MonthlyPatternService {
    static let shared = MonthlyPatternService()
    private init() {}

    private static let snapshotVersion = 1
    /// 요일 비교: 할 일이 이만큼 이상인 요일만 1등·꼴찌 후보
    static let minTodosPerWeekday = 3
    /// 별점 높은 날(4~5)이 이만큼 이상일 때만 「기분과 함께한 것」
    static let minHighMoodDays = 5
    /// 별점 낮은 날(1~2)이 이만큼 이상, 평소보다 할 일이 이만큼 많을 때만
    static let minLowMoodDays = 3
    static let lowMoodExtraTodos = 2
    /// 집중 시간대: 완료한 블록이 이만큼(분) 이상일 때만
    static let minFocusMinutes = 120
    static let focusFirstHour = 6
    static let focusLastHour = 23
    /// 「○개월째」를 셀 때 거슬러 볼 달 수
    private static let lookbackMonths = 12
    /// 이번 달을 볼 때 지난 달 요약이 없으면 이만큼 만들어 둠
    private static let backfillMonths = 3

    private var context: ModelContext { PersistenceController.shared.context }

    func pattern(year: Int, month: Int, plannerId: String?) -> MonthlyPattern? {
        let calendar = Calendar.current
        guard let start = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
              let end = calendar.date(byAdding: .month, value: 1, to: start) else { return nil }
        let today = calendar.startOfDay(for: .now)

        let data = monthData(start: start, end: end, plannerId: plannerId, today: today)
        let weekdays = orderedWeekdays(from: data)
        let (best, rest) = bestAndRest(weekdays)
        let (high, low) = moodPatterns(data)
        let focus = focusByHour(start: start, end: end, plannerId: plannerId)
        let topFocus = topFocusHour(focus)

        // 지난 달 요약: 없으면 만들어 두고(최근 3개월), 끝난 달이면 이번 달도 저장
        backfillSnapshots(before: start, plannerId: plannerId, today: today)
        if end <= today {
            saveSnapshot(PatternSnapshotPayload(bestWeekday: best, weekdayRates: weekdays.map(\.rate), topFocusHour: topFocus),
                         plannerId: plannerId, year: year, month: month)
        }
        let (streak, recordMonths) = bestWeekdayHistory(current: best, start: start, plannerId: plannerId)

        return MonthlyPattern(
            weekdays: weekdays,
            bestWeekday: best,
            restWeekday: rest,
            bestStreakMonths: streak,
            recordMonths: recordMonths,
            highMoodTodos: high,
            lowMoodLoad: low,
            focusByHour: focus,
            topFocusHour: topFocus
        )
    }

    // MARK: - 그달 데이터

    private struct DayData {
        let date: Date
        let rating: Int
        let total: Int
        let completedTitles: [String]
    }

    /// 오늘까지의 날만
    private func monthData(start: Date, end: Date, plannerId: String?, today: Date) -> [DayData] {
        let calendar = Calendar.current
        let distantPast = Date.distantPast
        let todoDescriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate { ($0.date ?? distantPast) >= start && ($0.date ?? distantPast) < end }
        )
        let todos = ((try? context.fetch(todoDescriptor)) ?? []).filter { plannerId == nil || $0.plannerId == plannerId || $0.plannerId == nil }
        let reportDescriptor = FetchDescriptor<DailyReportItem>(predicate: #Predicate { $0.date >= start && $0.date < end })
        let reports = ((try? context.fetch(reportDescriptor)) ?? []).filter { $0.endDate == nil && (plannerId == nil || $0.plannerId == plannerId) }

        var todosByDay: [Date: [TodoItem]] = [:]
        for todo in todos {
            guard let date = todo.date else { continue }
            todosByDay[calendar.startOfDay(for: date), default: []].append(todo)
        }
        // 「미룬 일도 완료율에 넣기」를 켠 플래너면 그날 미룬 일도 할 일 수에 넣는다 (못 한 일)
        var postponedByDay: [Date: Int] = [:]
        if PostponeStatsSetting.shared.isEnabled(plannerId: plannerId) {
            for entry in PostponeStatsService.shared.entries(in: start..<end, plannerId: plannerId) {
                postponedByDay[calendar.startOfDay(for: entry.day), default: 0] += 1
            }
        }
        var ratingByDay: [Date: Int] = [:]
        for report in reports {
            let stars = report.dayRatingRaw?.filter { $0 == "⭐" }.count ?? 0
            if stars > 0 { ratingByDay[calendar.startOfDay(for: report.date)] = stars }
        }

        var result: [DayData] = []
        var day = start
        while day < end, day <= today {
            let dayTodos = todosByDay[day] ?? []
            result.append(DayData(
                date: day,
                rating: ratingByDay[day] ?? 0,
                total: dayTodos.count + (postponedByDay[day] ?? 0),
                completedTitles: dayTodos.filter(\.isCompleted).map { $0.title.trimmingCharacters(in: .whitespaces) }
            ))
            guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
            day = next
        }
        return result
    }

    // MARK: - 요일

    private func orderedWeekdays(from days: [DayData]) -> [WeekdayPattern] {
        let calendar = Calendar.current
        let first = AppCalendar.localized.firstWeekday
        return (0..<7).map { offset in
            let weekday = (first - 1 + offset) % 7 + 1
            let matching = days.filter { calendar.component(.weekday, from: $0.date) == weekday }
            let rated = matching.filter { $0.rating > 0 }
            return WeekdayPattern(
                weekday: weekday,
                completed: matching.reduce(0) { $0 + $1.completedTitles.count },
                total: matching.reduce(0) { $0 + $1.total },
                averageRating: rated.isEmpty ? 0 : Double(rated.reduce(0) { $0 + $1.rating }) / Double(rated.count)
            )
        }
    }

    /// 할 일 3개 이상인 요일이 3개 이상일 때만. 1등 = 완료율 최고(같으면 많이 끝낸 요일), 쉬어 가는 날 = 최저
    private func bestAndRest(_ weekdays: [WeekdayPattern]) -> (Int?, Int?) {
        let candidates = weekdays.filter { $0.total >= Self.minTodosPerWeekday }
        guard candidates.count >= 3 else { return (nil, nil) }
        let best = candidates.max { ($0.rate, $0.completed) < ($1.rate, $1.completed) }
        let rest = candidates.min { ($0.rate, -$0.completed) < ($1.rate, -$1.completed) }
        guard let best else { return (nil, nil) }
        return (best.weekday, rest.flatMap { $0.weekday == best.weekday || $0.rate >= best.rate ? nil : $0.weekday })
    }

    // MARK: - 기분과 함께한 것

    private func moodPatterns(_ days: [DayData]) -> ([String], (low: Int, usual: Int)?) {
        let highDays = days.filter { $0.rating >= 4 }
        var chips: [String] = []
        if highDays.count >= Self.minHighMoodDays {
            var dayCount: [String: Int] = [:]
            for day in highDays {
                for title in Set(day.completedTitles) where !title.isEmpty {
                    dayCount[title, default: 0] += 1
                }
            }
            chips = dayCount
                .filter { Double($0.value) > Double(highDays.count) / 2 }
                .sorted { ($0.value, $1.key) > ($1.value, $0.key) }
                .prefix(5)
                .map(\.key)
        }

        let lowDays = days.filter { $0.rating > 0 && $0.rating <= 2 && $0.total > 0 }
        let otherDays = days.filter { !($0.rating > 0 && $0.rating <= 2) && $0.total > 0 }
        var load: (low: Int, usual: Int)?
        if lowDays.count >= Self.minLowMoodDays, !otherDays.isEmpty {
            let lowAverage = Double(lowDays.reduce(0) { $0 + $1.total }) / Double(lowDays.count)
            let usualAverage = Double(otherDays.reduce(0) { $0 + $1.total }) / Double(otherDays.count)
            if lowAverage - usualAverage >= Double(Self.lowMoodExtraTodos) {
                load = (Int(lowAverage.rounded()), Int(usualAverage.rounded()))
            }
        }
        return (chips, load)
    }

    // MARK: - 집중 시간대

    /// 완료한 타임블록을 시간대(6~23시)별 분으로. 밤 12시를 넘긴 블록은 다음 날 새벽이라 뺀다
    private func focusByHour(start: Date, end: Date, plannerId: String?) -> [Int] {
        let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.day >= start && $0.day < end && $0.isCompleted })
        let blocks = ((try? context.fetch(descriptor)) ?? []).filter { plannerId == nil || $0.plannerId == plannerId }
        var minutes = Array(repeating: 0, count: Self.focusLastHour - Self.focusFirstHour + 1)
        for block in blocks {
            for hour in Self.focusFirstHour...Self.focusLastHour {
                let overlap = min(block.endMinute, (hour + 1) * 60) - max(block.startMinute, hour * 60)
                if overlap > 0 { minutes[hour - Self.focusFirstHour] += overlap }
            }
        }
        return minutes
    }

    /// 2시간 연속 합이 가장 큰 시작 시각
    private func topFocusHour(_ minutes: [Int]) -> Int? {
        guard minutes.reduce(0, +) >= Self.minFocusMinutes, minutes.count >= 2 else { return nil }
        var bestIndex = 0
        var bestSum = -1
        for index in 0..<(minutes.count - 1) {
            let sum = minutes[index] + minutes[index + 1]
            if sum > bestSum { bestSum = sum; bestIndex = index }
        }
        return Self.focusFirstHour + bestIndex
    }

    // MARK: - 쌓이는 기록 (월별 요약)

    private func backfillSnapshots(before monthStart: Date, plannerId: String?, today: Date) {
        let calendar = Calendar.current
        for back in 1...Self.backfillMonths {
            guard let start = calendar.date(byAdding: .month, value: -back, to: monthStart),
                  let end = calendar.date(byAdding: .month, value: 1, to: start) else { continue }
            let parts = calendar.dateComponents([.year, .month], from: start)
            guard let year = parts.year, let month = parts.month,
                  loadSnapshot(plannerId: plannerId, year: year, month: month) == nil else { continue }
            let data = monthData(start: start, end: end, plannerId: plannerId, today: today)
            guard data.contains(where: { $0.total > 0 }) else { continue }
            let weekdays = orderedWeekdays(from: data)
            let (best, _) = bestAndRest(weekdays)
            let focus = topFocusHour(focusByHour(start: start, end: end, plannerId: plannerId))
            saveSnapshot(PatternSnapshotPayload(bestWeekday: best, weekdayRates: weekdays.map(\.rate), topFocusHour: focus),
                         plannerId: plannerId, year: year, month: month)
        }
    }

    /// (이번 달 포함 같은 1등 요일이 이어진 달 수, 요일 기록이 있는 달 수)
    private func bestWeekdayHistory(current: Int?, start: Date, plannerId: String?) -> (Int, Int) {
        let calendar = Calendar.current
        var streak = current == nil ? 0 : 1
        var counting = current != nil
        var records = current == nil ? 0 : 1
        for back in 1...Self.lookbackMonths {
            guard let monthStart = calendar.date(byAdding: .month, value: -back, to: start) else { break }
            let parts = calendar.dateComponents([.year, .month], from: monthStart)
            guard let year = parts.year, let month = parts.month,
                  let payload = loadSnapshot(plannerId: plannerId, year: year, month: month),
                  let best = payload.bestWeekday else {
                counting = false
                continue
            }
            records += 1
            if counting, best == current { streak += 1 } else { counting = false }
        }
        return (streak, records)
    }

    private func loadSnapshot(plannerId: String?, year: Int, month: Int) -> PatternSnapshotPayload? {
        let id = MonthlyInsightSnapshot.makeId(plannerId: plannerId, year: year, month: month)
        var descriptor = FetchDescriptor<MonthlyInsightSnapshot>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        guard let snapshot = try? context.fetch(descriptor).first, snapshot.version == Self.snapshotVersion else { return nil }
        return try? JSONDecoder().decode(PatternSnapshotPayload.self, from: snapshot.payload)
    }

    private func saveSnapshot(_ payload: PatternSnapshotPayload, plannerId: String?, year: Int, month: Int) {
        guard let data = try? JSONEncoder().encode(payload) else { return }
        let id = MonthlyInsightSnapshot.makeId(plannerId: plannerId, year: year, month: month)
        var descriptor = FetchDescriptor<MonthlyInsightSnapshot>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        if let existing = try? context.fetch(descriptor).first {
            guard existing.payload != data || existing.version != Self.snapshotVersion else { return }
            existing.payload = data
            existing.version = Self.snapshotVersion
        } else {
            context.insert(MonthlyInsightSnapshot(plannerId: plannerId, year: year, month: month, version: Self.snapshotVersion, payload: data))
        }
        do {
            try context.save()
        } catch {
            AppLogger.shared.error("Pattern", "월별 요약 저장 실패 \(error.localizedDescription)")
        }
    }
}
