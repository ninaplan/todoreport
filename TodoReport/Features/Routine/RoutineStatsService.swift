import Foundation
import SwiftData

/// 루틴 하루 상태
enum RoutineDayStatus: Equatable {
    /// 완료
    case kept
    /// 할 일이 있었는데 완료 안 함 (지난 날)
    case missed
    /// 할 날인데 할 일이 없음 (이 항목만 삭제·다른 날로 옮김·수집함으로 보냄 — 구분 못 하는 건 알고 둔 한계)
    case rest
    /// 오늘, 아직 안 함 (못 지킨 날로 세지 않음)
    case pending
    /// 아직 안 온 할 날
    case upcoming
    /// 할 날 아님 (규칙에 안 맞음·루틴 만들기 전·끝난 뒤)
    case off
}

struct RoutineDay: Identifiable {
    let date: Date
    let status: RoutineDayStatus
    var id: Date { date }
}

struct RoutineStat: Identifiable {
    let id: String
    let title: String
    /// 「매일」「평일」「월·수·금」
    let ruleText: String
    let days: [RoutineDay]
    /// 오늘 기준 이어지고 있는 연속 지킨 날 (기간 밖 포함)
    let currentStreak: Int

    var keptCount: Int { days.filter { $0.status == .kept }.count }
    /// 「지킨 날/할 날」의 할 날 = 지킴 + 못 지킴 (쉬는 날·오늘 안 한 것·미래는 빼고)
    var countedDays: Int { days.filter { $0.status == .kept || $0.status == .missed }.count }
    var keptRate: Double { countedDays == 0 ? 0 : Double(keptCount) / Double(countedDays) }
}

/// 루틴(「루틴으로 기록」이 켜진 반복 할 일) 기간별 기록. 주간·월간 리포트가 같이 쓴다. 읽기 전용
final class RoutineStatsService {
    static let shared = RoutineStatsService()
    private init() {}

    /// 연속 기록은 이만큼 거슬러 올라가 센다
    private static let streakLookbackDays = 120

    private var context: ModelContext { PersistenceController.shared.context }

    /// `period` 안의 날짜(하루씩)마다 루틴 상태. 지금 플래너의 켜진 루틴만, 그 기간에 할 날이 하루라도 있는 것만
    func stats(in period: DateInterval, plannerId: String?) -> [RoutineStat] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)
        let periodStart = calendar.startOfDay(for: period.start)

        var periodDays: [Date] = []
        var cursor = periodStart
        while cursor < period.end {
            periodDays.append(cursor)
            guard let next = calendar.date(byAdding: .day, value: 1, to: cursor) else { break }
            cursor = next
        }
        guard !periodDays.isEmpty else { return [] }

        let allSeries = (try? context.fetch(FetchDescriptor<RecurringSeries>(sortBy: [SortDescriptor(\.createdAt)]))) ?? []
        let plannerSeries = allSeries.filter { plannerId == nil || $0.plannerId == plannerId }
        let chains = Self.makeChains(plannerSeries).filter { $0.latest.isRoutine }
        guard !chains.isEmpty else { return [] }

        // 기간 + 연속 기록용 앞쪽까지 반복 할 일을 한 번에 읽음
        let lookbackStart = calendar.date(byAdding: .day, value: -Self.streakLookbackDays, to: min(today, periodStart)) ?? periodStart
        let fetchEnd = max(period.end, calendar.date(byAdding: .day, value: 1, to: today) ?? period.end)
        let allIds = Set(chains.flatMap { $0.segments.map(\.series.id) })
        let todosBySeries = fetchRoutineTodos(from: lookbackStart, to: fetchEnd, seriesIds: allIds)

        return chains.compactMap { chain -> RoutineStat? in
            guard let latestRule = chain.latest.decodedRule else { return nil }
            let days = periodDays.map { RoutineDay(date: $0, status: status(of: chain, on: $0, today: today, todosBySeries: todosBySeries)) }
            guard days.contains(where: { $0.status != .off }) else { return nil }
            return RoutineStat(
                id: chain.latest.id,
                title: chain.latest.title,
                ruleText: Self.shortRuleText(latestRule),
                days: days,
                currentStreak: streak(of: chain, today: today, todosBySeries: todosBySeries)
            )
        }
    }

    // MARK: - 이어진 반복 묶기

    /// 주기를 「이후 모두」로 바꾸면 반복이 새로 생긴다(`previousSeriesId`로 앞 반복을 가리킴).
    /// 리포트에서는 이어진 반복들을 한 줄(루틴 하나)로 센다. 앞 반복이 없으면 반복 하나 = 한 줄 (예전과 같음)
    private struct RoutineChain {
        /// 켜진 반복만, 시작일 순 (그날 규칙은 그날 시작일이 가장 늦은 반복 것)
        let segments: [(series: RecurringSeries, rule: RecurrenceRule)]
        /// 이름·규칙 표시와 루틴 스위치 기준
        var latest: RecurringSeries { segments[segments.count - 1].series }

        /// 그날을 포함하는(시작일 ≤ 그날 ≤ 끝 날짜) 반복 중 가장 늦게 시작한 것. 없으면 그날 전에 시작한 마지막 반복(→ 끝난 뒤라 「할 날 아님」)
        /// (끝난 앞 반복의 종료일을 나중에 없애 다시 돌게 한 경우, 끝난 뒷 반복 대신 다시 도는 앞 반복을 고르기 위해)
        func segment(on day: Date) -> (series: RecurringSeries, rule: RecurrenceRule)? {
            let calendar = Calendar.current
            let started = segments.filter { calendar.startOfDay(for: $0.series.originDate) <= day }
            let covering = started.last(where: { segment in
                segment.series.endDate.map { calendar.startOfDay(for: $0) >= day } ?? true
            })
            return covering ?? started.last
        }
    }

    /// 이어진 반복 묶음 수 상한 (고리·잘못된 값으로 끝없이 돌지 않게)
    private static let maxChainLength = 50

    private static func makeChains(_ seriesList: [RecurringSeries]) -> [RoutineChain] {
        let byId = Dictionary(seriesList.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let referenced = Set(seriesList.compactMap(\.previousSeriesId))
        // 다른 반복이 앞 반복으로 가리키지 않는 것 = 묶음의 맨 끝(가장 최근). 최근에 만든 것부터
        let heads = seriesList.filter { !referenced.contains($0.id) }.sorted { $0.createdAt > $1.createdAt }

        var claimed: Set<String> = []
        var chains: [RoutineChain] = []
        for head in heads {
            var members: [RecurringSeries] = []
            var visited: Set<String> = []
            var current: RecurringSeries? = head
            while let series = current, !visited.contains(series.id), !claimed.contains(series.id), visited.count < maxChainLength {
                visited.insert(series.id)
                members.append(series)
                current = series.previousSeriesId.flatMap { byId[$0] }
            }
            claimed.formUnion(visited)
            // 꺼진 반복은 예전처럼 세지 않음 (시작한 날 바로 주기를 바꾼 반복 등 — 할 날이 하루도 없음)
            let segments = members
                .filter(\.isActive)
                .compactMap { series in series.decodedRule.map { (series: series, rule: $0) } }
                .sorted { $0.series.originDate < $1.series.originDate }
            guard !segments.isEmpty else { continue }
            chains.append(RoutineChain(segments: segments))
        }
        // 화면 순서는 예전처럼 반복을 만든 순서 (묶음은 첫 반복 기준 → 주기를 바꿔도 줄 위치가 그대로)
        return chains.sorted { $0.segments[0].series.createdAt < $1.segments[0].series.createdAt }
    }

    // MARK: - 하루 상태

    private func status(of chain: RoutineChain, on day: Date, today: Date, todosBySeries: [String: [Date: [TodoItem]]]) -> RoutineDayStatus {
        guard let segment = chain.segment(on: day) else { return .off }
        return status(of: segment.series, rule: segment.rule, on: day, today: today, todosOnDay: todosBySeries[segment.series.id]?[day])
    }

    private func status(of series: RecurringSeries, rule: RecurrenceRule, on day: Date, today: Date, todosOnDay: [TodoItem]?) -> RoutineDayStatus {
        let calendar = Calendar.current
        let origin = calendar.startOfDay(for: series.originDate)
        if day < origin { return .off }
        if let end = series.endDate, day > calendar.startOfDay(for: end) { return .off }

        if let todos = todosOnDay, !todos.isEmpty {
            // 그날 루틴 할 일이 있으면 (다른 날에서 옮겨 온 것 포함) 그걸로 판단
            if todos.contains(where: \.isCompleted) { return .kept }
            if day < today { return .missed }
            return day == today ? .pending : .upcoming
        }
        guard rule.matches(date: day, origin: origin) else { return .off }
        if day > today { return .upcoming }
        if day == today { return .pending }
        return .rest
    }

    /// 오늘부터 거꾸로: 지킴 +1, 쉬는 날·할 날 아님·오늘 아직 = 건너뜀, 못 지킴 = 멈춤. 이어진 앞 반복까지 넘어가며 셈
    private func streak(of chain: RoutineChain, today: Date, todosBySeries: [String: [Date: [TodoItem]]]) -> Int {
        let calendar = Calendar.current
        let firstOrigin = calendar.startOfDay(for: chain.segments[0].series.originDate)
        var count = 0
        var day = today
        for _ in 0..<Self.streakLookbackDays {
            switch status(of: chain, on: day, today: today, todosBySeries: todosBySeries) {
            case .kept: count += 1
            case .missed: return count
            case .rest, .off, .pending, .upcoming: break
            }
            if day <= firstOrigin { break }
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    // MARK: - 읽기

    /// 반복 id → (날짜 0시 → 그날 할 일들)
    private func fetchRoutineTodos(from start: Date, to end: Date, seriesIds: Set<String>) -> [String: [Date: [TodoItem]]] {
        let distantPast = Date.distantPast
        let descriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate {
                $0.recurrenceId != nil && ($0.date ?? distantPast) >= start && ($0.date ?? distantPast) < end
            }
        )
        let todos = (try? context.fetch(descriptor)) ?? []
        let calendar = Calendar.current
        var result: [String: [Date: [TodoItem]]] = [:]
        for todo in todos {
            guard let seriesId = todo.recurrenceId, seriesIds.contains(seriesId), let date = todo.date else { continue }
            result[seriesId, default: [:]][calendar.startOfDay(for: date), default: []].append(todo)
        }
        return result
    }

    // MARK: - 규칙 짧은 이름

    /// 리포트 줄이 좁아서 반복 설정 이름보다 짧게: 매일 / 평일 / 주말 / 월·수·금 / 격주 월·수 / 매월 / 매년
    static func shortRuleText(_ rule: RecurrenceRule) -> String {
        switch rule {
        case .daily: return String(localized: "매일")
        case .weekdays: return String(localized: "평일")
        case .weekends: return String(localized: "주말")
        case .weekly(let days): return weekdayList(days)
        case .biweekly(let days): return String(localized: "격주 \(weekdayList(days))")
        case .monthly: return String(localized: "매월")
        case .yearly: return String(localized: "매년")
        }
    }

    private static func weekdayList(_ indices: [Int]) -> String {
        // 0=일 … 6=토 → 지역 설정 요일 이름 (짧게)
        let symbols = Calendar.current.veryShortStandaloneWeekdaySymbols
        let firstWeekday = AppCalendar.localized.firstWeekday - 1
        let ordered = indices.sorted { ($0 - firstWeekday + 7) % 7 < ($1 - firstWeekday + 7) % 7 }
        return ordered.compactMap { $0 < symbols.count ? symbols[$0] : nil }.joined(separator: "·")
    }
}
