import Foundation
import SwiftData

struct ReportTodoEntry: Identifiable {
    let id: String
    let title: String
    let date: Date
    let isCompleted: Bool
    /// 「미룬 할 일 통계에 포함」으로 들어온 줄이면 실제 할 일 id. 일반 줄은 nil
    var postponedTodoId: String? = nil
    /// 미룬 할 일의 지금 날짜 (수집함이면 nil)
    var postponedTo: Date? = nil

    var isPostponed: Bool { postponedTodoId != nil }
    /// 탭했을 때 열 할 일
    var todoId: String { postponedTodoId ?? id }
}

/// 리포트 집계 한 줄: 할 일 또는 그날 미룬 일(못 한 일로 셈)
private struct ReportStatItem {
    let entry: ReportTodoEntry
    let categoryId: String?

    var date: Date { entry.date }
    var isCompleted: Bool { entry.isCompleted }

    init?(todo: TodoItem) {
        guard let date = todo.date else { return nil }
        entry = ReportTodoEntry(id: todo.id, title: todo.title, date: date, isCompleted: todo.isCompleted)
        categoryId = todo.categoryId
    }

    init(postponed: PostponedStatEntry) {
        entry = ReportTodoEntry(
            id: "\(postponed.todoId)#postponed-\(Int(postponed.day.timeIntervalSince1970))",
            title: postponed.title,
            date: postponed.day,
            isCompleted: false,
            postponedTodoId: postponed.todoId,
            postponedTo: postponed.currentDate
        )
        categoryId = postponed.categoryId
    }
}

struct ReviewTimelineEntry: Identifiable {
    let id: String
    let date: Date
    let rating: Double
    let review: String
}

struct WeeklyReportData {
    let period: DateInterval
    let completionRate: Double
    let averageRating: Double
    let streakDays: Int
    let dailyCompletionRates: [DailyRate]
    let dailyRatings: [DailyRatingPoint]
    let categoryStats: [CategoryStat]
    let todos: [ReportTodoEntry]
    let reviewTimeline: [ReviewTimelineEntry]
}

struct MonthlyReportData {
    let period: DateInterval
    let completionRate: Double
    let averageRating: Double
    let streakDays: Int
    let weeklyCompletionRates: [WeeklyRate]
    let weeklyRatings: [WeeklyRatingPoint]
    let dailyRatings: [DailyRatingPoint]
    let categoryStats: [CategoryStat]
    let todos: [ReportTodoEntry]
    let reviewTimeline: [ReviewTimelineEntry]
    /// 기분 달력용 날짜별 기록 (1일부터 말일까지)
    let days: [MonthDayRecord]
    /// 「이달에 해낸 것」
    let achievements: MonthAchievements
}

/// 월간 「이달에 해낸 것」 카드 데이터
struct MonthAchievements {
    let doneCount: Int
    /// 가장 빛난 날 (기록이 없으면 nil)
    let bestDay: MonthDayRecord?
    /// 2번 이상 미루다 끝낸 일 (많이 미룬 순)
    let finallyDone: [FinallyDoneEntry]

    static let empty = MonthAchievements(doneCount: 0, bestDay: nil, finallyDone: [])

    /// 별점을 이만큼 이상 매긴 달만 별점으로 고른다 (가끔 매긴 별점이 결과를 좌우하지 않게)
    static let minRatedDaysForRating = 20
    /// 가장 빛난 날 후보 완료율
    static let bestDayRateThreshold = 0.8
    /// 가장 빛난 날은 할 일이 이만큼 이상인 날을 먼저 본다 (1개 끝낸 100% 날이 1등이 되지 않게)
    static let minTodosForBestDay = 3
    /// 「드디어 해냈어!」 기준 미룬 횟수
    static let finallyMinPostpones = 2

    /// 가장 빛난 날 (니나 결정 2026-11-29, 순서 수정)
    /// ① 완료율로 먼저 거름: 80% 이상 (없으면 그달 가장 높은 완료율). 할 일 3개 이상인 날이 있으면 그 날들만
    /// ② 별점을 20번 이상 매긴 달이면 남은 날 중 가장 높은 별점인 날
    /// ③ 가장 많이 끝낸 날 → 완료율 높은 날 → 나중 날짜
    /// (처음엔 별점을 먼저 걸러서 「별점 5 · 완료율 14% · 1개」가 뽑혔음 → 완료율을 먼저)
    static func pickBestDay(from days: [MonthDayRecord], today: Date) -> MonthDayRecord? {
        var candidates = days.filter { $0.date <= today && $0.total > 0 && $0.completed > 0 }
        guard !candidates.isEmpty else { return nil }

        let busyDays = candidates.filter { $0.total >= minTodosForBestDay }
        if !busyDays.isEmpty { candidates = busyDays }

        let threshold = min(bestDayRateThreshold, candidates.map(\.completionRate).max() ?? 0)
        candidates = candidates.filter { $0.completionRate >= threshold }

        let ratedCount = days.filter { $0.date <= today && $0.rating > 0 }.count
        if ratedCount >= minRatedDaysForRating, let topRating = candidates.map(\.rating).max(), topRating > 0 {
            candidates = candidates.filter { $0.rating == topRating }
        }

        let best = candidates.max { a, b in
            if a.completed != b.completed { return a.completed < b.completed }
            if a.completionRate != b.completionRate { return a.completionRate < b.completionRate }
            return a.date < b.date
        }
        return best
    }
}

struct FinallyDoneEntry: Identifiable {
    let id: String
    let title: String
    let date: Date
    let postponeCount: Int
}

/// 월간 기분 달력 한 칸
struct MonthDayRecord: Identifiable {
    let date: Date
    /// 별점 0~5 (0 = 없음)
    let rating: Int
    let completed: Int
    let total: Int
    /// 하루 리뷰 첫 줄 (없으면 nil)
    let reviewFirstLine: String?

    var id: Date { date }
    var completionRate: Double { total == 0 ? 0 : Double(completed) / Double(total) }
}

struct DailyRate: Identifiable {
    let id = UUID()
    let weekday: String
    let rate: Double
}

struct DailyRatingPoint: Identifiable {
    let id = UUID()
    let weekday: String
    let rating: Double
}

struct WeeklyRate: Identifiable {
    let id = UUID()
    let label: String
    let rate: Double
}

struct WeeklyRatingPoint: Identifiable {
    let id = UUID()
    let label: String
    let rating: Double
}

struct CategoryStat: Identifiable {
    let id = UUID()
    let name: String
    let colorHex: String
    let icon: String
    let rate: Double
    let completed: Int
    let total: Int
    let todos: [ReportTodoEntry]
    let isUncategorized: Bool

    /// 이 기간에 할 일이 하나라도 있는지. 없으면 화면에서 회색 링·막대에 「–」로 보인다
    var hasRecords: Bool { total > 0 }
}

struct PeriodReportChartData {
    struct Entry { let label: String; let rate: Double }
    struct RatingEntry { let label: String; let rating: Double }
    struct CategoryEntry { let name: String; let rate: Double; let completed: Int; let total: Int }
    struct ReviewEntry { let date: String; let review: String; let rating: Double }
    let rates: [Entry]
    let ratings: [RatingEntry]
    let categories: [CategoryEntry]
    let reviews: [ReviewEntry]
}

final class ReportService {
    static let shared = ReportService()
    private init() {}

    private var context: ModelContext { PersistenceController.shared.context }
    private let calendar = Calendar.current

    func fetchWeeklyReport(startingFrom monday: Date) async -> WeeklyReportData {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: monday)
        guard let end = calendar.date(byAdding: .day, value: 7, to: start) else {
            return emptyWeekly(start: start)
        }

        let plannerId = PlannerService.shared.selectedPlanner?.id
        let todos = excludingHiddenCategoryTodos(
            fetchTodos(in: start..<end, plannerId: plannerId),
            plannerId: plannerId
        )
        let reports = fetchReports(in: start..<end, plannerId: plannerId)
        let categories = fetchCategories(plannerId: plannerId)
        let statItems = makeStatItems(todos: todos, range: start..<end, plannerId: plannerId)

        let today = calendar.startOfDay(for: .now)
        var dailyRates: [DailyRate] = []
        var dailyRatings: [DailyRatingPoint] = []

        for i in 0..<7 {
            guard let dayStart = calendar.date(byAdding: .day, value: i, to: start),
                  let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) else { continue }
            let dayTodos = statItems.filter { $0.date >= dayStart && $0.date < dayEnd }
            let rate = dayTodos.isEmpty ? 0 : Double(dayTodos.filter { $0.isCompleted }.count) / Double(dayTodos.count)
            // 요일 이름은 실제 날짜로 (예전엔 「월~일」 고정이라 일요일 시작이면 한 칸씩 밀리고 영어에서도 한국어로 나왔음)
            let weekdayLabel = dayStart.formatted(.dateTime.weekday(.abbreviated))
            dailyRates.append(DailyRate(weekday: weekdayLabel, rate: rate))

            let report = reports.first { $0.date >= dayStart && $0.date < dayEnd }
            let ratingValue = ratingDouble(report?.dayRatingRaw)
            dailyRatings.append(DailyRatingPoint(weekday: weekdayLabel, rating: ratingValue))
        }

        let avgRate = elapsedCompletionRate(statItems, today: today)
        let ratedDays = dailyRatings.filter { $0.rating > 0 }
        let avgRating = ratedDays.isEmpty ? 0 : ratedDays.map(\.rating).reduce(0, +) / Double(ratedDays.count)
        // 연속 달성은 요약 카드에서 「집중 시간」으로 교체됨 → 365일 스캔 생략 (필드는 호환용으로 0)
        let streak = 0

        let todoEntries = statItems.map(\.entry).sorted { $0.date < $1.date }

        let reviewTimeline = reports
            .filter { !$0.review.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .sorted { $0.date < $1.date }
            .map { ReviewTimelineEntry(id: $0.id, date: $0.date, rating: ratingDouble($0.dayRatingRaw), review: $0.review) }

        return WeeklyReportData(
            period: DateInterval(start: start, end: end),
            completionRate: avgRate,
            averageRating: avgRating,
            streakDays: streak,
            dailyCompletionRates: dailyRates,
            dailyRatings: dailyRatings,
            categoryStats: buildCategoryStats(todos: statItems, categories: categories),
            todos: todoEntries,
            reviewTimeline: reviewTimeline
        )
    }

    func fetchMonthlyReport(year: Int, month: Int) async -> MonthlyReportData {
        let calendar = Calendar.current
        guard let start = calendar.date(from: DateComponents(year: year, month: month, day: 1)),
              let end = calendar.date(byAdding: .month, value: 1, to: start) else {
            return emptyMonthly(start: .now)
        }

        let plannerId = PlannerService.shared.selectedPlanner?.id
        let todos = excludingHiddenCategoryTodos(
            fetchTodos(in: start..<end, plannerId: plannerId),
            plannerId: plannerId
        )
        let reports = fetchReports(in: start..<end, plannerId: plannerId)
        let categories = fetchCategories(plannerId: plannerId)
        let statItems = makeStatItems(todos: todos, range: start..<end, plannerId: plannerId)

        // 주차별 집계
        let today = calendar.startOfDay(for: .now)
        var weeklyRates: [WeeklyRate] = []
        var weeklyRatings: [WeeklyRatingPoint] = []
        var weekStart = start
        var weekIndex = 1

        while weekStart < end {
            guard let weekEnd = calendar.date(byAdding: .day, value: 7, to: weekStart) else { break }
            let actualEnd = min(weekEnd, end)
            let label = String(localized: "\(weekIndex)주차")

            let weekTodos = statItems.filter { $0.date >= weekStart && $0.date < actualEnd }
            let rate = weekTodos.isEmpty ? 0 : Double(weekTodos.filter { $0.isCompleted }.count) / Double(weekTodos.count)
            weeklyRates.append(WeeklyRate(label: label, rate: rate))

            let weekReports = reports.filter { $0.date >= weekStart && $0.date < actualEnd }
            let ratedReports = weekReports.filter { $0.dayRatingRaw != nil }
            let avgRating = ratedReports.isEmpty
                ? 0
                : ratedReports.map { ratingDouble($0.dayRatingRaw) }.reduce(0, +) / Double(ratedReports.count)
            weeklyRatings.append(WeeklyRatingPoint(label: label, rating: avgRating))

            weekStart = weekEnd
            weekIndex += 1
        }

        let avgRate = elapsedCompletionRate(statItems, today: today)
        let ratedWeeks = weeklyRatings.filter { $0.rating > 0 }
        let avgRating = ratedWeeks.isEmpty ? 0 : ratedWeeks.map(\.rating).reduce(0, +) / Double(ratedWeeks.count)
        // 연속 달성은 요약 카드에서 「집중 시간」으로 교체됨 → 365일 스캔 생략 (필드는 호환용으로 0)
        let streak = 0

        // 일별 별점 집계 (꺾은선 그래프용)
        let daysInMonth = calendar.range(of: .day, in: .month, for: start)?.count ?? 30
        var dailyRatings: [DailyRatingPoint] = []
        var days: [MonthDayRecord] = []
        for i in 0..<daysInMonth {
            guard let dayStart = calendar.date(byAdding: .day, value: i, to: start),
                  let dayEnd = calendar.date(byAdding: .day, value: 1, to: dayStart) else { continue }
            let report = reports.first { $0.date >= dayStart && $0.date < dayEnd }
            let rating = ratingDouble(report?.dayRatingRaw)
            dailyRatings.append(DailyRatingPoint(weekday: "\(i + 1)", rating: rating))

            let dayTodos = statItems.filter { $0.date >= dayStart && $0.date < dayEnd }
            let firstLine = report?.review
                .split(whereSeparator: \.isNewline)
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .first { !$0.isEmpty }
            days.append(MonthDayRecord(
                date: dayStart,
                rating: Int(rating.rounded()),
                completed: dayTodos.filter(\.isCompleted).count,
                total: dayTodos.count,
                reviewFirstLine: firstLine
            ))
        }

        let todoEntries = statItems.map(\.entry).sorted { $0.date < $1.date }

        let reviewTimeline = reports
            .filter { !$0.review.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .sorted { $0.date < $1.date }
            .map { ReviewTimelineEntry(id: $0.id, date: $0.date, rating: ratingDouble($0.dayRatingRaw), review: $0.review) }


        return MonthlyReportData(
            period: DateInterval(start: start, end: end),
            completionRate: avgRate,
            averageRating: avgRating,
            streakDays: streak,
            weeklyCompletionRates: weeklyRates,
            weeklyRatings: weeklyRatings,
            dailyRatings: dailyRatings,
            categoryStats: buildCategoryStats(todos: statItems, categories: categories),
            todos: todoEntries,
            reviewTimeline: reviewTimeline,
            days: days,
            achievements: MonthAchievements(
                doneCount: todos.filter(\.isCompleted).count,
                bestDay: MonthAchievements.pickBestDay(from: days, today: today),
                finallyDone: todos
                    .filter { $0.isCompleted && $0.postponeCount >= MonthAchievements.finallyMinPostpones }
                    .compactMap { item -> FinallyDoneEntry? in
                        guard let date = item.date else { return nil }
                        return FinallyDoneEntry(id: item.id, title: item.title, date: date, postponeCount: item.postponeCount)
                    }
                    .sorted { ($0.postponeCount, $0.date) > ($1.postponeCount, $1.date) }
            )
        )
    }

    // MARK: - 기간 리포트 저장 (주간/월간)

    func savePeriodReport(
        period: DateInterval,
        title: String,
        comment: String,
        completionRate: Double,
        avgRating: Double,
        chartData: PeriodReportChartData? = nil
    ) async throws {
        guard let planner = PlannerService.shared.selectedPlanner,
              planner.isNotionConnected,
              let dbId = planner.notionReportDBId else { return }

        var mapping = planner.decodedReportPropsMapping
        let token = planner.resolvedNotionToken

        // 기간완료율 속성 자동 생성 (없으면)
        if mapping.periodCompletionRate == nil {
            if let propName = await autoCreateAndSavePeriodCompletionRateProp(
                planner: planner, dbId: dbId, token: token
            ) {
                mapping.periodCompletionRate = propName
            }
        }

        let rating = dayRatingFromAverage(avgRating)
        let start = calendar.startOfDay(for: period.start)
        let existing = findPeriodReport(startDate: start, endDate: period.end, plannerId: planner.id)

        // 로컬 먼저 (offline-first)
        let localItem = saveLocalPeriodReport(
            start: start, end: period.end,
            comment: comment, completionRate: completionRate,
            rating: rating, plannerId: planner.id,
            existing: existing
        )

        // Notion 전송
        let endInclusive = calendar.date(byAdding: .day, value: -1, to: period.end) ?? period.end
        var body: [String: Any] = [
            "dbId": dbId,
            "date": seoulDateString(from: start),
            "endDate": seoulDateString(from: endInclusive),
            "title": title,
            "completionRate": completionRate,
            "review": comment,
        ]
        let notionPageIdForSave = resolvedNotionPageId(for: localItem)
        if !notionPageIdForSave.isEmpty { body["notionPageId"] = notionPageIdForSave }
        if let v = mapping.date   { body["dateProp"] = v }
        if let v = mapping.review { body["reviewProp"] = v }
        if let ratingProp = mapping.rating {
            body["ratingProp"] = ratingProp
            if let r = rating { body["rating"] = r.rawValue }
        }
        if let prop = mapping.periodCompletionRate {
            body["periodCompletionRateProp"] = prop
            body["periodCompletionRate"] = completionRate
        }
        if let data = chartData {
            body["chartRates"] = data.rates.map { ["label": $0.label, "rate": $0.rate] as [String: Any] }
            if !data.ratings.isEmpty {
                body["chartRatings"] = data.ratings.map { ["label": $0.label, "rating": $0.rating] as [String: Any] }
            }
            if !data.categories.isEmpty {
                body["chartCategories"] = data.categories.map {
                    ["name": $0.name, "rate": $0.rate, "completed": $0.completed, "total": $0.total] as [String: Any]
                }
            }
            if !data.reviews.isEmpty {
                body["chartReviews"] = data.reviews.map {
                    ["date": $0.date, "review": $0.review, "rating": $0.rating] as [String: Any]
                }
            }
        }

        let response: NotionSaveResponse = try await APIClient.shared.post(
            "/api/notion/daily-report", body: AnyEncodableDict(body), token: token
        )

        // notionPageId 로컬 갱신
        let itemId = localItem.id
        let descriptor = FetchDescriptor<DailyReportItem>(
            predicate: #Predicate { $0.id == itemId }
        )
        if let item = try? context.fetch(descriptor).first {
            item.notionPageId = response.id
            try? context.save()
        }
    }

    // MARK: - 기간완료율 속성 자동 생성

    private func autoCreateAndSavePeriodCompletionRateProp(
        planner: Planner, dbId: String, token: String?
    ) async -> String? {
        struct AddPropResponse: Decodable { let propertyName: String }
        struct AddPropBody: Encodable {
            let propertyName: String
            let type: String
            let format: String
        }
        do {
            let response: AddPropResponse = try await APIClient.shared.post(
                "/api/notion/databases/\(dbId)/add-property",
                // 영어 앱이면 영어 이름 (영어 템플릿 「Period Rate」와 같게 → 이미 있으면 서버가 그 속성을 그대로 씀)
                body: AddPropBody(propertyName: NotionContentLanguage.isKorean ? "기간완료율" : "Period Rate", type: "number", format: "percent"),
                token: token
            )
            var updated = planner
            var mapping = planner.decodedReportPropsMapping
            mapping.periodCompletionRate = response.propertyName
            if let data = try? JSONEncoder().encode(mapping),
               let json = String(data: data, encoding: .utf8) {
                updated.reportPropsMapping = json
            }
            try? await PlannerService.shared.savePlanner(updated)
            return response.propertyName
        } catch {
            print("[ReportService] ⚠️ 기간완료율 속성 생성 실패 - \(error)")
            return nil
        }
    }

    // MARK: - 기간 리포트 리뷰 조회 (저장 시트용)

    /// 노션·로컬에 저장된 주간/월간 리뷰를 불러온다. 노션 연결 시 Notion을 우선 동기화한다.
    /// 내보내기 창 「한 줄 리뷰」: 노션 없이 기기에만 저장 (노션 저장 창 리뷰와 같은 곳 — 기간 리포트 DailyReportItem)
    /// 노션에 저장하면 savePeriodReport가 같은 줄을 갱신하고 노션으로 보냄
    func savePeriodReviewLocally(period: DateInterval, review: String, completionRate: Double, avgRating: Double) {
        guard let planner = PlannerService.shared.selectedPlanner else { return }
        let start = calendar.startOfDay(for: period.start)
        let existing = findPeriodReport(startDate: start, endDate: period.end, plannerId: planner.id)
        guard existing?.review != review else { return }
        if existing == nil, review.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return }
        _ = saveLocalPeriodReport(
            start: start, end: period.end,
            comment: review, completionRate: completionRate,
            rating: dayRatingFromAverage(avgRating), plannerId: planner.id,
            existing: existing
        )
    }

    func fetchSavedPeriodReview(for period: DateInterval) async -> String {
        guard let planner = PlannerService.shared.selectedPlanner else { return "" }
        let plannerId = planner.id
        let start = calendar.startOfDay(for: period.start)

        if planner.isNotionConnected, planner.notionReportDBId != nil {
            await syncPeriodReportFromNotion(for: period)
        }

        return findPeriodReport(startDate: start, endDate: period.end, plannerId: plannerId)?.review ?? ""
    }

    private func syncPeriodReportFromNotion(for period: DateInterval) async {
        guard let planner = PlannerService.shared.selectedPlanner,
              planner.isNotionConnected,
              let dbId = planner.notionReportDBId else { return }

        let mapping = planner.decodedReportPropsMapping
        let token = planner.resolvedNotionToken
        let start = calendar.startOfDay(for: period.start)
        let endInclusive = calendar.date(byAdding: .day, value: -1, to: period.end) ?? period.end

        var params: [String: String] = [
            "date": seoulDateString(from: start),
            "endDate": seoulDateString(from: endInclusive),
            "dbId": dbId,
        ]
        if let v = mapping.date   { params["dateProp"] = v }
        if let v = mapping.review { params["reviewProp"] = v }
        if let v = mapping.rating { params["ratingProp"] = v }
        if let v = mapping.ratingPropType { params["ratingPropType"] = v }

        do {
            let response: PeriodNotionReportResponse? = try await APIClient.shared.get(
                "/api/notion/daily-report", params: params, token: token
            )
            guard let response else { return }
            if !response.notionPageId.isEmpty, isDailyReportPage(notionPageId: response.notionPageId) {
                AppLogger.shared.warn("ReportService", "기간 리포트 조회가 데일리 페이지와 충돌 — 무시 pageId=\(response.notionPageId)")
                return
            }
            upsertPeriodFromNotion(
                response,
                start: start,
                end: period.end,
                plannerId: planner.id
            )
        } catch {
            AppLogger.shared.warn("ReportService", "기간 리포트 Notion 조회 실패 - \(error.localizedDescription)")
        }
    }

    private func upsertPeriodFromNotion(
        _ response: PeriodNotionReportResponse,
        start: Date,
        end: Date,
        plannerId: String
    ) {
        let pageId = response.notionPageId
        let reviewText = response.review ?? ""

        if !pageId.isEmpty {
            let byPageId = FetchDescriptor<DailyReportItem>(
                predicate: #Predicate { $0.notionPageId == pageId }
            )
            if let existing = try? context.fetch(byPageId).first, let existingEnd = existing.endDate {
                let existingEndDay = calendar.startOfDay(for: existingEnd)
                let targetEndDay = calendar.startOfDay(for: end)
                if calendar.isDate(existingEndDay, inSameDayAs: targetEndDay) {
                    existing.review = reviewText
                    existing.notionPageId = pageId
                    existing.endDate = end
                    existing.date = start
                    existing.plannerId = plannerId
                    if response.completionRate > 0 {
                        existing.completionRate = response.completionRate
                        existing.periodCompletionRate = response.completionRate
                    }
                    try? context.save()
                    return
                }
            }
        }

        if let existing = findPeriodReport(startDate: start, endDate: end, plannerId: plannerId) {
            if shouldRejectDailyReviewCollision(
                reviewText: reviewText, start: start, plannerId: plannerId, existingPeriodReview: existing.review
            ) {
                return
            }
            existing.review = reviewText
            if !pageId.isEmpty { existing.notionPageId = pageId }
            try? context.save()
            return
        }

        guard !pageId.isEmpty || !reviewText.isEmpty else { return }

        if shouldRejectDailyReviewCollision(
            reviewText: reviewText, start: start, plannerId: plannerId, existingPeriodReview: nil
        ) {
            return
        }

        let item = DailyReportItem(
            date: start,
            review: reviewText,
            completionRate: response.completionRate,
            notionPageId: pageId,
            plannerId: plannerId,
            endDate: end,
            periodCompletionRate: response.completionRate > 0 ? response.completionRate : nil
        )
        context.insert(item)
        try? context.save()
    }

    // MARK: - 기간 리포트 로컬 헬퍼

    private func findPeriodReport(startDate: Date, endDate: Date, plannerId: String) -> DailyReportItem? {
        let normalizedStart = calendar.startOfDay(for: startDate)
        let normalizedEnd = calendar.startOfDay(for: endDate)
        let inclusiveEnd = calendar.date(byAdding: .day, value: -1, to: normalizedEnd) ?? normalizedEnd
        let all = (try? context.fetch(FetchDescriptor<DailyReportItem>())) ?? []

        let periodItems = all.filter { item in
            item.plannerId == plannerId &&
            item.endDate != nil &&
            calendar.isDate(item.date, inSameDayAs: normalizedStart)
        }

        if let exact = periodItems.first(where: { item in
            guard let itemEnd = item.endDate else { return false }
            let itemEndDay = calendar.startOfDay(for: itemEnd)
            return calendar.isDate(itemEndDay, inSameDayAs: normalizedEnd) ||
                calendar.isDate(itemEndDay, inSameDayAs: inclusiveEnd)
        }) {
            return exact
        }

        return nil
    }

    /// Notion PATCH 시 데일리 pageId를 기간 리포트로 오용하지 않도록 필터
    private func resolvedNotionPageId(for item: DailyReportItem) -> String {
        let pageId = item.notionPageId
        guard !pageId.isEmpty, !isDailyReportPage(notionPageId: pageId) else { return "" }
        return pageId
    }

    /// 노션 pageId가 데일리 리포트(단일 날짜)에만 연결돼 있으면 true
    private func isDailyReportPage(notionPageId: String) -> Bool {
        let descriptor = FetchDescriptor<DailyReportItem>(
            predicate: #Predicate { $0.notionPageId == notionPageId }
        )
        let items = (try? context.fetch(descriptor)) ?? []
        if items.contains(where: { $0.endDate != nil }) { return false }
        return items.contains(where: { $0.endDate == nil })
    }

    private func findDailyReport(startDate: Date, plannerId: String) -> DailyReportItem? {
        let normalizedStart = calendar.startOfDay(for: startDate)
        let all = (try? context.fetch(FetchDescriptor<DailyReportItem>())) ?? []
        return all.first { item in
            item.plannerId == plannerId &&
            item.endDate == nil &&
            calendar.isDate(item.date, inSameDayAs: normalizedStart)
        }
    }

    /// 노션 GET이 데일리 리포트를 반환한 경우 기간 리뷰 필드 오염 방지
    private func shouldRejectDailyReviewCollision(
        reviewText: String,
        start: Date,
        plannerId: String,
        existingPeriodReview: String?
    ) -> Bool {
        guard !reviewText.isEmpty,
              let daily = findDailyReport(startDate: start, plannerId: plannerId),
              daily.review == reviewText else { return false }

        if let existingPeriodReview, existingPeriodReview != reviewText, !existingPeriodReview.isEmpty {
            AppLogger.shared.warn("ReportService", "데일리 리뷰로 기간 리뷰 덮어쓰기 방지")
            return true
        }

        if existingPeriodReview == nil {
            AppLogger.shared.warn("ReportService", "데일리 리뷰를 기간 리포트로 오인 — 무시")
            return true
        }

        return false
    }

    private func saveLocalPeriodReport(
        start: Date, end: Date,
        comment: String, completionRate: Double,
        rating: DayRating?, plannerId: String,
        existing: DailyReportItem?
    ) -> DailyReportItem {
        if let item = existing {
            item.review = comment
            item.completionRate = completionRate
            item.periodCompletionRate = completionRate
            item.dayRatingRaw = rating?.rawValue
            item.endDate = end
            try? context.save()
            return item
        }
        let item = DailyReportItem(
            date: start, review: comment,
            completionRate: completionRate,
            dayRatingRaw: rating?.rawValue,
            plannerId: plannerId,
            endDate: end,
            periodCompletionRate: completionRate
        )
        context.insert(item)
        try? context.save()
        return item
    }

    private func dayRatingFromAverage(_ avg: Double) -> DayRating? {
        guard avg > 0 else { return nil }
        switch avg {
        case ..<1.5: return .one
        case ..<2.5: return .two
        case ..<3.5: return .three
        case ..<4.5: return .four
        default:     return .five
        }
    }

    private func seoulDateString(from date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        fmt.timeZone = TimeZone(identifier: "Asia/Seoul")
        return fmt.string(from: date)
    }

    // MARK: - SwiftData Fetch

    func hasTodos(in range: Range<Date>) async -> Bool {
        let plannerId = PlannerService.shared.selectedPlanner?.id
        return !fetchTodos(in: range, plannerId: plannerId).isEmpty
    }

    func hasDailyReport(in range: Range<Date>) async -> Bool {
        let plannerId = PlannerService.shared.selectedPlanner?.id
        return !fetchReports(in: range, plannerId: plannerId).isEmpty
    }

    func hasNotionDailyReport(in range: Range<Date>) async -> Bool {
        let plannerId = PlannerService.shared.selectedPlanner?.id
        let reports = fetchReports(in: range, plannerId: plannerId)
        return reports.contains { !$0.notionPageId.isEmpty }
    }

    /// 기간 완료율 = 오늘까지 날짜의 할 일 중 끝낸 것 ÷ 전체.
    /// 예전엔 날(주)마다 완료율의 평균이라 할 일 없는 날도 0%로 들어가 숫자가 낮아졌음.
    /// 아직 안 온 날의 할 일은 빼서, 진행 중인 기간에 미리 잡아 둔 할 일이 완료율을 깎지 않게 함.
    private func elapsedCompletionRate(_ todos: [ReportStatItem], today: Date) -> Double {
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else { return 0 }
        let elapsed = todos.filter { $0.date < tomorrow }
        guard !elapsed.isEmpty else { return 0 }
        return Double(elapsed.filter(\.isCompleted).count) / Double(elapsed.count)
    }

    private func fetchTodos(in range: Range<Date>, plannerId: String?) -> [TodoItem] {
        let start = range.lowerBound
        let end = range.upperBound
        let distantPast = Date.distantPast
        let descriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate { ($0.date ?? distantPast) >= start && ($0.date ?? distantPast) < end }
        )
        let all = (try? context.fetch(descriptor)) ?? []
        guard let pid = plannerId else { return all }
        return all.filter { $0.plannerId == pid || $0.plannerId == nil }
    }

    private func fetchReports(in range: Range<Date>, plannerId: String?) -> [DailyReportItem] {
        let start = range.lowerBound
        let end = range.upperBound
        let descriptor = FetchDescriptor<DailyReportItem>(
            predicate: #Predicate { $0.date >= start && $0.date < end }
        )
        let all = (try? context.fetch(descriptor)) ?? []
        // 기간 리포트(endDate != nil) 제외 — 데일리 리포트만 집계에 사용
        let dailyOnly = all.filter { $0.endDate == nil }
        guard let pid = plannerId else { return dailyOnly }
        return dailyOnly.filter { $0.plannerId == pid }
    }

    private func fetchCategories(plannerId: String?) -> [CategoryItem] {
        let descriptor = FetchDescriptor<CategoryItem>(
            sortBy: [SortDescriptor(\.sortOrder)]
        )
        let all = (try? context.fetch(descriptor)) ?? []
        let pid = plannerId
        return all.filter { $0.statusRaw != "archived" && !$0.isHidden && ($0.plannerId == pid || $0.plannerId == nil) }
    }

    private func hiddenCategoryIds(plannerId: String?) -> Set<String> {
        let all = (try? context.fetch(FetchDescriptor<CategoryItem>())) ?? []
        let hidden = all.filter(\.isHidden)
        guard let pid = plannerId else {
            return Set(hidden.map(\.id))
        }
        return Set(hidden.filter { $0.plannerId == pid || $0.plannerId == nil }.map(\.id))
    }

    private func excludingHiddenCategoryTodos(_ todos: [TodoItem], plannerId: String?) -> [TodoItem] {
        let hiddenIds = hiddenCategoryIds(plannerId: plannerId)
        return todos.filter { todo in
            guard let categoryId = todo.categoryId else { return true }
            return !hiddenIds.contains(categoryId)
        }
    }

    // MARK: - 집계 헬퍼

    private func buildCategoryStats(todos: [ReportStatItem], categories: [CategoryItem]) -> [CategoryStat] {
        let activeCategoryIds = Set(categories.map(\.id))
        // 설정 순서(sortOrder) 그대로. 할 일이 없는 카테고리도 넣는다 (화면에서 회색 「기록 없음」)
        var stats: [CategoryStat] = categories.map { category in
            let catTodos = todos.filter { $0.categoryId == category.id }
            let completed = catTodos.filter { $0.isCompleted }.count
            let total = catTodos.count
            return CategoryStat(
                name: category.name,
                colorHex: category.colorHex,
                icon: category.icon,
                rate: total > 0 ? Double(completed) / Double(total) : 0,
                completed: completed,
                total: total,
                todos: reportTodoEntries(from: catTodos),
                isUncategorized: false
            )
        }

        // categoryId nil · 숨김/삭제된 카테고리 등 활성 목록 밖 할일 → 미분류
        let uncategorizedTodos = todos.filter { todo in
            guard let categoryId = todo.categoryId else { return true }
            return !activeCategoryIds.contains(categoryId)
        }
        if !uncategorizedTodos.isEmpty {
            let completed = uncategorizedTodos.filter { $0.isCompleted }.count
            let total = uncategorizedTodos.count
            stats.append(CategoryStat(
                name: String(localized: "미분류"),
                colorHex: "#AEAEB2",
                icon: "tag.slash",
                rate: Double(completed) / Double(total),
                completed: completed,
                total: total,
                todos: reportTodoEntries(from: uncategorizedTodos),
                isUncategorized: true
            ))
        }

        // 미분류는 맨 뒤 (위에서 append). 완료율 순 정렬은 하지 않는다
        return stats
    }

    private func reportTodoEntries(from items: [ReportStatItem]) -> [ReportTodoEntry] {
        items.map(\.entry)
    }

    /// 할 일 + (「미룬 할 일 통계에 포함」을 켠 플래너면) 그 기간에 미룬 일. 숨긴 카테고리는 뺀다
    private func makeStatItems(todos: [TodoItem], range: Range<Date>, plannerId: String?) -> [ReportStatItem] {
        let items = todos.compactMap { ReportStatItem(todo: $0) }
        guard PostponeStatsSetting.shared.isEnabled(plannerId: plannerId) else { return items }
        let hiddenIds = hiddenCategoryIds(plannerId: plannerId)
        let postponed = PostponeStatsService.shared.entries(in: range, plannerId: plannerId)
            .filter { entry in
                guard let categoryId = entry.categoryId else { return true }
                return !hiddenIds.contains(categoryId)
            }
            .map { ReportStatItem(postponed: $0) }
        return items + postponed
    }

    private func ratingDouble(_ raw: String?) -> Double {
        guard let raw else { return 0 }
        return Double(raw.filter { $0 == "⭐" }.count)
    }

    // 연속 달성: 어제까지 기준, 설정된 기준에 따라 투두 데이터로 판정
    private func calculateStreak(plannerId: String?, calendar: Calendar) -> Int {
        let today = calendar.startOfDay(for: .now)
        guard let yesterday = calendar.date(byAdding: .day, value: -1, to: today),
              let rangeStart = calendar.date(byAdding: .day, value: -365, to: yesterday),
              let rangeEnd = calendar.date(byAdding: .day, value: 2, to: yesterday) else {
            return 0
        }

        let todos = fetchTodos(in: rangeStart..<rangeEnd, plannerId: plannerId)
        let criteria = StreakCriteria.current
        var streak = 0
        var checkDate = yesterday

        for _ in 0..<365 {
            guard let nextDate = calendar.date(byAdding: .day, value: 1, to: checkDate) else { break }
            let dayTodos = todos.filter {
                guard let date = $0.date else { return false }
                return date >= checkDate && date < nextDate
            }
            guard criteria.isDaySatisfied(todos: dayTodos) else { break }
            streak += 1
            guard let prevDate = calendar.date(byAdding: .day, value: -1, to: checkDate) else { break }
            checkDate = prevDate
        }
        return streak
    }

    // MARK: - 빈 데이터

    private func emptyWeekly(start: Date) -> WeeklyReportData {
        WeeklyReportData(
            period: DateInterval(start: start, end: start),
            completionRate: 0, averageRating: 0, streakDays: 0,
            dailyCompletionRates: [], dailyRatings: [], categoryStats: [], todos: [], reviewTimeline: []
        )
    }

    private func emptyMonthly(start: Date) -> MonthlyReportData {
        MonthlyReportData(
            period: DateInterval(start: start, end: start),
            completionRate: 0, averageRating: 0, streakDays: 0,
            weeklyCompletionRates: [], weeklyRatings: [], dailyRatings: [], categoryStats: [], todos: [], reviewTimeline: [],
            days: [],
            achievements: .empty
        )
    }
}

// MARK: - Private helpers

private struct NotionSaveResponse: Decodable {
    let id: String
}

private struct PeriodNotionReportResponse: Decodable {
    let id: String?
    let date: String?
    let review: String?
    let rating: String?
    let completionRate: Double
    let notionPageId: String

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        date = try container.decodeIfPresent(String.self, forKey: .date)
        review = try container.decodeIfPresent(String.self, forKey: .review)
        rating = try container.decodeIfPresent(String.self, forKey: .rating)
        completionRate = try container.decodeIfPresent(Double.self, forKey: .completionRate) ?? 0
        notionPageId = try container.decodeIfPresent(String.self, forKey: .notionPageId)
            ?? id
            ?? ""
    }

    private enum CodingKeys: String, CodingKey {
        case id, date, review, rating, completionRate, notionPageId
    }
}

private struct AnyEncodableDict: Encodable {
    private let value: [String: Any]
    init(_ value: [String: Any]) { self.value = value }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: RawKey.self)
        for (key, val) in value {
            let k = RawKey(key)
            switch val {
            case let v as String:            try container.encode(v, forKey: k)
            case let v as Bool:              try container.encode(v, forKey: k)
            case let v as Int:               try container.encode(v, forKey: k)
            case let v as Double:            try container.encode(v, forKey: k)
            case let arr as [[String: Any]]:
                var nested = container.nestedUnkeyedContainer(forKey: k)
                for dict in arr { try nested.encode(AnyEncodableDict(dict)) }
            default: break
            }
        }
    }

    private struct RawKey: CodingKey {
        var stringValue: String
        var intValue: Int? { nil }
        init(_ s: String) { stringValue = s }
        init?(stringValue: String) { self.stringValue = stringValue }
        init?(intValue: Int) { return nil }
    }
}
