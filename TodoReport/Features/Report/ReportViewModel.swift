import Foundation
import SwiftUI

enum ReportPeriod: String, CaseIterable {
    case weekly  = "주간"
    case monthly = "월간"

    var localizedTitle: LocalizedStringKey {
        LocalizedStringKey(rawValue)
    }
}

@Observable
final class ReportViewModel {
    var selectedPeriod: ReportPeriod = .weekly
    var isLoading: Bool = false

    private(set) var weeklyReport: WeeklyReportData?
    private(set) var monthlyReport: MonthlyReportData?
    /// 「집중 시간」·「시간 사용」 (타임라인 블록 집계). 기간 리포트가 바뀔 때마다 다시 계산
    private(set) var timeUsage: TimeBlockUsageSummary = .empty
    /// 루틴 기록 (주간 「이번 주 루틴」·월간 「나의 루틴」). 기간 리포트가 바뀔 때마다 다시 계산
    private(set) var routineStats: [RoutineStat] = []
    /// 월간 「나의 패턴」 (월간일 때만)
    private(set) var monthlyPattern: MonthlyPattern?

    // 현재 보여주는 기간의 오프셋 (0 = 이번 주/월)
    private(set) var periodOffset: Int = 0
    /// 화면에 불러와진 기간. 바뀌는 순간 본문이 좌우로 슬라이드된다
    private(set) var loadedPeriodOffset: Int?

    // Paywall
    var showPaywall: Bool = false
    private(set) var paywallMessage: String = ""

    // 카드 편집 시트
    var showCardEditor: Bool = false

    // 리포트 내보내기 창 (요약 리포트 + 한 줄 리뷰 + 이미지 · 노션)
    var showExportSheet: Bool = false
    private(set) var exportSummary: ReportSummary?
    /// 한 줄 리뷰 (기간 리포트 리뷰와 같은 곳에 저장 → 노션 리뷰)
    var exportReview: String = ""
    var showExportPaywall: Bool = false
    var showExportNotionAlert: Bool = false
    var exportNotionSaved: Bool = false
    private(set) var exportNotionError: String?

    // 노션 연결 유도
    var showNotionConnectAlert: Bool = false
    var showMigrationSheet: Bool = false

    private(set) var isSyncing: Bool = false
    private(set) var isSavingToNotion: Bool = false
    private(set) var isPreparingSave: Bool = false
    var notionSaveSuccess: Bool = false

    // Save editor
    var showSaveEditor: Bool = false
    private(set) var pendingPeriod: DateInterval?
    private(set) var pendingPeriodTitle: String = ""
    private(set) var pendingNotionTitle: String = ""
    private(set) var pendingAvgRating: Double = 0
    private(set) var pendingCompletionRate: Double = 0
    private var pendingChartData: PeriodReportChartData?
    var pendingInitialReview: String = ""
    var notionSaveError: String?

    private var isPro: Bool { SubscriptionManager.shared.isPro }

    private let service = ReportService.shared
    private let calendar = Calendar.current
    @ObservationIgnored private var isHandlingForegroundRefresh = false
    @ObservationIgnored private var notionSyncTask: Task<Void, Never>?

    // MARK: - Computed

    var isNotionConnected: Bool {
        PlannerService.shared.selectedPlanner?.isNotionConnected == true
    }

    var periodTitle: String {
        switch selectedPeriod {
        case .weekly:
            guard let report = weeklyReport else { return "" }
            return formatWeeklyPeriod(report.period)
        case .monthly:
            guard let report = monthlyReport else { return "" }
            return formatMonthlyPeriod(report.period)
        }
    }

    var canGoNext: Bool { periodOffset < 0 }

    // MARK: - Actions

    func goToPreviousPeriod() {
        periodOffset -= 1
        clearCurrentPeriodReport()
        Task {
            await fetchReport()
            if !hasLocalReportForCurrentPeriod {
                await fetchReportWithNotionSync()
            } else {
                await performBackgroundNotionSync(quiet: true)
            }
        }
    }

    func goToNextPeriod() {
        guard canGoNext else { return }
        periodOffset += 1
        clearCurrentPeriodReport()
        Task {
            await fetchReport()
            if !hasLocalReportForCurrentPeriod {
                await fetchReportWithNotionSync()
            } else {
                await performBackgroundNotionSync(quiet: true)
            }
        }
    }

    func onPeriodChanged() {
        periodOffset = 0
        clearCurrentPeriodReport()
        Task {
            await fetchReport()
            if !hasLocalReportForCurrentPeriod {
                await fetchReportWithNotionSync()
            } else {
                await performBackgroundNotionSync(quiet: true)
            }
        }
    }

    /// 리포트 탭을 다시 탭 → 이번 주(이번 달)로
    func goToCurrentPeriod() {
        guard periodOffset != 0 else { return }
        onPeriodChanged()
    }

    func onPlannerChanged() {
        weeklyReport = nil
        monthlyReport = nil
        periodOffset = 0
        ReportNotificationManager.shared.rescheduleAll()
        Task { await fetchReportWithNotionSync() }
    }

    private func clearCurrentPeriodReport() {
        switch selectedPeriod {
        case .weekly:
            weeklyReport = nil
        case .monthly:
            monthlyReport = nil
        }
    }

    func cancelNotionConnect() {
        showNotionConnectAlert = false
    }

    func confirmNotionConnect() {
        showNotionConnectAlert = false
        showMigrationSheet = true
    }

    func openCardEditor() {
        showCardEditor = true
    }

    func dismissCardEditor() {
        showCardEditor = false
    }

    /// 루틴은 반복 할 일(Pro)에서 나오므로 무료 사용자는 예시만 → 「Pro ›」
    func openRoutinePaywall() {
        paywallMessage = String(localized: "루틴 기록은 Pro 기능이에요")
        showPaywall = true
    }

    func openCategoryTimePaywall() {
        paywallMessage = String(localized: "카테고리별 시간은 Pro 기능이에요")
        showPaywall = true
    }

    func openFocusTimePaywall() {
        paywallMessage = String(localized: "집중한 시간은 Pro 기능이에요")
        showPaywall = true
    }

    func openPatternPaywall() {
        paywallMessage = String(localized: "집중 시간대 분석은 Pro 기능이에요")
        showPaywall = true
    }

    private func refreshRoutineStats() {
        let period: DateInterval?
        switch selectedPeriod {
        case .weekly: period = weeklyReport?.period
        case .monthly: period = monthlyReport?.period
        }
        // Pro 여부로 거르지 않음: 앱 시작 직후엔 구독 확인 전이라 isPro가 잠깐 false → 빈 목록이 남았음. 잠금은 화면이 판단
        guard let period else { routineStats = []; monthlyPattern = nil; return }
        let plannerId = PlannerService.shared.selectedPlanner?.id
        routineStats = RoutineStatsService.shared.stats(in: period, plannerId: plannerId)
        if selectedPeriod == .monthly {
            let parts = Calendar.current.dateComponents([.year, .month], from: period.start)
            monthlyPattern = MonthlyPatternService.shared.pattern(year: parts.year ?? 0, month: parts.month ?? 0, plannerId: plannerId)
        } else {
            monthlyPattern = nil
        }
    }

    func dismissPaywall() {
        showPaywall = false
        paywallMessage = ""
    }

    // MARK: - 리포트 내보내기

    func openExportSheet() {
        exportSummary = buildExportSummary()
        exportReview = ""
        exportNotionError = nil
        showExportSheet = true
        guard let period = currentPeriod else { return }
        Task {
            let saved = await service.fetchSavedPeriodReview(for: period)
            // 기다리는 사이 사용자가 이미 쓰기 시작했으면 덮어쓰지 않음
            if exportReview.isEmpty { exportReview = saved }
        }
    }

    func dismissExportSheet() {
        showExportSheet = false
    }

    /// 창을 닫거나 이미지로 저장할 때: 한 줄 리뷰를 기기에 저장 (노션은 「노션에 저장」을 눌렀을 때만)
    func saveExportReviewLocally() {
        guard let period = currentPeriod else { return }
        let (rate, rating) = currentRateAndRating
        service.savePeriodReviewLocally(period: period, review: exportReview.trimmingCharacters(in: .whitespacesAndNewlines),
                                        completionRate: rate, avgRating: rating)
    }

    /// 「노션에 저장」: 입력 창 없이 한 줄 리뷰를 그대로 리뷰로
    func saveExportToNotion() async {
        guard isPro else {
            paywallMessage = String(localized: "노션에 리포트 저장하기는 Pro 기능이에요")
            showExportPaywall = true
            return
        }
        guard isNotionConnected else {
            showExportNotionAlert = true
            return
        }
        guard preparePendingSave() != nil else { return }
        await confirmSave(comment: exportReview.trimmingCharacters(in: .whitespacesAndNewlines))
        // confirmSave는 리포트 화면용 알림 값을 씀 → 내보내기 창 안 알림으로 옮김
        if notionSaveSuccess {
            notionSaveSuccess = false
            exportNotionSaved = true
        }
        if let error = notionSaveError {
            notionSaveError = nil
            exportNotionError = error
        }
    }

    /// 내보내기는 Pro (니나 결정 2026-11-29 — 부실한 무료 이미지보다 Pro 기능으로)
    func openExportPaywall() {
        paywallMessage = String(localized: "요약 리포트 내보내기는 Pro 기능이에요")
        showExportPaywall = true
    }

    func dismissExportPaywall() {
        showExportPaywall = false
        paywallMessage = ""
    }

    func cancelExportNotionConnect() {
        showExportNotionAlert = false
    }

    /// 내보내기 창을 닫고 노션 연결(이주) 화면으로
    func confirmExportNotionConnect() {
        showExportNotionAlert = false
        showExportSheet = false
        Task {
            try? await Task.sleep(for: .milliseconds(450))
            showMigrationSheet = true
        }
    }

    func dismissExportNotionSaved() {
        exportNotionSaved = false
    }

    func dismissExportNotionError() {
        exportNotionError = nil
    }

    private var currentPeriod: DateInterval? {
        selectedPeriod == .weekly ? weeklyReport?.period : monthlyReport?.period
    }

    private var currentRateAndRating: (Double, Double) {
        switch selectedPeriod {
        case .weekly: return (weeklyReport?.completionRate ?? 0, weeklyReport?.averageRating ?? 0)
        case .monthly: return (monthlyReport?.completionRate ?? 0, monthlyReport?.averageRating ?? 0)
        }
    }

    private func buildExportSummary() -> ReportSummary? {
        switch selectedPeriod {
        case .weekly:
            guard let report = weeklyReport else { return nil }
            return ReportSummaryBuilder.weekly(report: report, routines: routineStats,
                                               focusMinutes: timeUsage.completedMinutes)
        case .monthly:
            guard let report = monthlyReport else { return nil }
            return ReportSummaryBuilder.monthly(report: report, periodText: periodTitle, routines: routineStats, pattern: monthlyPattern,
                                                focusMinutes: timeUsage.completedMinutes,
                                                plannerId: PlannerService.shared.selectedPlanner?.id)
        }
    }

    func prepareSave() {
        guard isPro else {
            paywallMessage = String(localized: "노션에 리포트 저장하기는 Pro 기능이에요")
            showPaywall = true
            return
        }
        guard isNotionConnected else {
            showNotionConnectAlert = true
            return
        }
        guard let period = preparePendingSave() else { return }
        pendingInitialReview = ""
        showSaveEditor = true
        isPreparingSave = true
        Task {
            defer { isPreparingSave = false }
            pendingInitialReview = await service.fetchSavedPeriodReview(for: period)
        }
    }

    /// 노션 저장에 보낼 기간·제목·그래프 값 채우기 (예전 노션 저장 창과 내보내기 창이 같이 씀)
    private func preparePendingSave() -> DateInterval? {
        let period: DateInterval
        let notionTitleText: String
        let chartData: PeriodReportChartData

        switch selectedPeriod {
        case .weekly:
            guard let report = weeklyReport else { return nil }
            period = report.period
            pendingPeriodTitle = periodTitle
            notionTitleText = notionTitle(for: report.period, type: .weekly)
            pendingAvgRating = report.averageRating
            pendingCompletionRate = report.completionRate
            chartData = PeriodReportChartData(
                rates: report.dailyCompletionRates.map { .init(label: $0.weekday, rate: $0.rate) },
                ratings: report.dailyRatings.map { .init(label: $0.weekday, rating: $0.rating) },
                categories: notionCategoryStats(report.categoryStats),
                reviews: reviewEntries(from: report.reviewTimeline)
            )
        case .monthly:
            guard let report = monthlyReport else { return nil }
            period = report.period
            pendingPeriodTitle = periodTitle
            notionTitleText = notionTitle(for: report.period, type: .monthly)
            pendingAvgRating = report.averageRating
            pendingCompletionRate = report.completionRate
            chartData = PeriodReportChartData(
                rates: report.weeklyCompletionRates.map { .init(label: $0.label, rate: $0.rate) },
                ratings: report.weeklyRatings.map { .init(label: $0.label, rating: $0.rating) },
                categories: notionCategoryStats(report.categoryStats),
                reviews: reviewEntries(from: report.reviewTimeline)
            )
        }

        pendingPeriod = period
        pendingNotionTitle = notionTitleText
        // 노션 제목 언어 확인용 (영어 앱인데 한국어로 저장되는 문제 추적, 2026-12-06)
        AppLogger.shared.info("ReportVM", "노션 제목=\(notionTitleText) lang=\(NotionContentLanguage.current) locale=\(Locale.current.identifier) bundle=\(Bundle.main.preferredLocalizations.first ?? "nil")")
        pendingChartData = chartData
        return period
    }

    func confirmSave(comment: String) async {
        guard let period = pendingPeriod else { return }
        isSavingToNotion = true
        showSaveEditor = false
        defer { isSavingToNotion = false }
        do {
            try await service.savePeriodReport(
                period: period,
                title: pendingNotionTitle,
                comment: comment,
                completionRate: pendingCompletionRate,
                avgRating: pendingAvgRating,
                chartData: pendingChartData
            )
            notionSaveSuccess = true
        } catch {
            print("[ReportVM] ❌ 저장 실패 - \(error)")
            notionSaveError = error.localizedDescription
        }
        pendingPeriod = nil
        pendingChartData = nil
        pendingInitialReview = ""
    }

    func dismissSaveError() {
        notionSaveError = nil
    }

    func cancelSave() {
        showSaveEditor = false
        isPreparingSave = false
        pendingPeriod = nil
        pendingChartData = nil
        pendingInitialReview = ""
    }

    func dismissNotionSaveSuccess() {
        notionSaveSuccess = false
    }

    // MARK: - Data

    func handleForegroundRefresh() async {
        guard !isHandlingForegroundRefresh else { return }
        isHandlingForegroundRefresh = true
        do {
            defer { isHandlingForegroundRefresh = false }
            await fetchReportWithNotionSync()
        }
    }

    /// 로컬(SwiftData)만 조회 — 기간 이동 시 사용
    func fetchReport() async {
        let hadLocal = hasLocalReportForCurrentPeriod
        if !hadLocal { isLoading = true }
        do {
            defer { isLoading = false }
            guard !Task.isCancelled else { return }
            if !hadLocal { await Task.yield() }
            await loadLocalReport()
        }
    }

    /// 화면 최초 진입·pull-to-refresh·포그라운드 복귀 — 로컬 먼저, 백그라운드 Notion sync
    func fetchReportWithNotionSync() async {
        let hadLocal = hasLocalReportForCurrentPeriod
        await fetchReport()
        await performBackgroundNotionSync(quiet: hadLocal)
    }

    private var hasLocalReportForCurrentPeriod: Bool {
        switch selectedPeriod {
        case .weekly: return weeklyReport != nil
        case .monthly: return monthlyReport != nil
        }
    }

    @MainActor
    private func loadLocalReport() async {
        switch selectedPeriod {
        case .weekly:
            let weekStart = startOfCurrentWeek(offset: periodOffset)
            weeklyReport = await service.fetchWeeklyReport(startingFrom: weekStart)
        case .monthly:
            let (year, month) = yearMonthOfCurrent(offset: periodOffset)
            monthlyReport = await service.fetchMonthlyReport(year: year, month: month)
        }
        refreshTimeUsage()
        loadedPeriodOffset = periodOffset
    }

    /// 막대 구간은 완료율 그래프와 같게: 주간 = 하루씩, 월간 = 7일씩
    private func refreshTimeUsage() {
        refreshRoutineStats()
        let calendar = Calendar.current
        switch selectedPeriod {
        case .weekly:
            guard let report = weeklyReport else { timeUsage = .empty; return }
            let ranges: [Range<Date>] = (0..<7).compactMap { offset in
                guard let start = calendar.date(byAdding: .day, value: offset, to: report.period.start),
                      let end = calendar.date(byAdding: .day, value: 1, to: start) else { return nil }
                return start..<end
            }
            timeUsage = TimeBlockService.shared.usageSummary(
                ranges: ranges,
                labels: report.dailyCompletionRates.map(\.weekday)
            )
        case .monthly:
            guard let report = monthlyReport else { timeUsage = .empty; return }
            var ranges: [Range<Date>] = []
            var weekStart = report.period.start
            while weekStart < report.period.end {
                let weekEnd = min(calendar.date(byAdding: .day, value: 7, to: weekStart) ?? report.period.end, report.period.end)
                ranges.append(weekStart..<weekEnd)
                weekStart = weekEnd
            }
            timeUsage = TimeBlockService.shared.usageSummary(
                ranges: ranges,
                labels: report.weeklyCompletionRates.map(\.label)
            )
        }
    }

    @MainActor
    private func reloadLocalReport(animated: Bool) async {
        switch selectedPeriod {
        case .weekly:
            let weekStart = startOfCurrentWeek(offset: periodOffset)
            let updated = await service.fetchWeeklyReport(startingFrom: weekStart)
            if animated, weeklyReport != nil {
                withAnimation(.easeInOut(duration: 0.3)) { weeklyReport = updated }
            } else {
                weeklyReport = updated
            }
            refreshTimeUsage()
        case .monthly:
            let (year, month) = yearMonthOfCurrent(offset: periodOffset)
            let updated = await service.fetchMonthlyReport(year: year, month: month)
            if animated, monthlyReport != nil {
                withAnimation(.easeInOut(duration: 0.3)) { monthlyReport = updated }
            } else {
                monthlyReport = updated
            }
            refreshTimeUsage()
        }
    }

    @MainActor
    private func performBackgroundNotionSync(quiet: Bool) async {
        notionSyncTask?.cancel()
        let task = Task { @MainActor in
            do {
                defer {
                    isSyncing = false
                    notionSyncTask = nil
                }
                if !quiet { isSyncing = true }

                switch selectedPeriod {
                case .weekly:
                    let weekStart = startOfCurrentWeek(offset: periodOffset)
                    await syncMissingDays(from: weekStart, count: 7, manageSyncingFlag: false)
                case .monthly:
                    let (year, month) = yearMonthOfCurrent(offset: periodOffset)
                    let monthStart = calendar.date(from: DateComponents(year: year, month: month, day: 1)) ?? .now
                    let daysInMonth = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 30
                    await syncMissingDays(from: monthStart, count: daysInMonth, manageSyncingFlag: false)
                }

                await reloadLocalReport(animated: quiet)
            }
        }
        notionSyncTask = task
        await task.value
    }

    // MARK: - Notion Sync (없는 날짜만, 병렬 처리)

    private func syncMissingDays(from start: Date, count: Int, manageSyncingFlag: Bool = true) async {
        let planner = PlannerService.shared.selectedPlanner
        guard planner?.isNotionConnected == true else { return }

        let performSync = {
            let todoService = TodoService.shared
            let calendar = self.calendar

            var daysToSync: [Date] = []
            for i in 0..<count {
                guard let dayStart = calendar.date(byAdding: .day, value: i, to: start),
                      let dayEnd   = calendar.date(byAdding: .day, value: 1, to: dayStart) else { continue }
                if dayStart > calendar.startOfDay(for: .now) { continue }
                let hasTodos        = await self.service.hasTodos(in: dayStart..<dayEnd)
                let hasNotionReport = await self.service.hasNotionDailyReport(in: dayStart..<dayEnd)
                if !hasTodos || !hasNotionReport { daysToSync.append(dayStart) }
            }

            guard !daysToSync.isEmpty else { return }

            await withTaskGroup(of: Void.self) { group in
                for dayStart in daysToSync {
                    group.addTask {
                        await todoService.syncTodosFromNotion(for: dayStart)
                        await DailyReportService().syncReportFromNotion(for: dayStart)
                    }
                }
            }
        }

        if manageSyncingFlag {
            do {
                isSyncing = true
                defer { isSyncing = false }
                await performSync()
            }
        } else {
            await performSync()
        }
    }

    // MARK: - Helpers

    private func startOfCurrentWeek(offset: Int) -> Date {
        let startWeekday = UserDefaults.standard.string(forKey: "startWeekday") ?? "월"
        let firstWeekdayNum = startWeekday == "일" ? 1 : 2  // 일=Sunday=1, 월=Monday=2
        let today = calendar.startOfDay(for: .now)
        let todayWeekday = calendar.component(.weekday, from: today)  // 1=Sun...7=Sat
        let daysBack = (todayWeekday - firstWeekdayNum + 7) % 7
        let weekStart = calendar.date(byAdding: .day, value: -daysBack, to: today) ?? today
        return calendar.date(byAdding: .weekOfYear, value: offset, to: weekStart) ?? weekStart
    }

    private func yearMonthOfCurrent(offset: Int) -> (Int, Int) {
        guard let shifted = calendar.date(byAdding: .month, value: offset, to: .now) else {
            let comps = calendar.dateComponents([.year, .month], from: .now)
            return (comps.year ?? 2026, comps.month ?? 1)
        }
        let comps = calendar.dateComponents([.year, .month], from: shifted)
        return (comps.year ?? 2026, comps.month ?? 1)
    }

    private func formatWeeklyPeriod(_ interval: DateInterval) -> String {
        let endDate = calendar.date(byAdding: .day, value: -1, to: interval.end) ?? interval.end
        let formatter = DateIntervalFormatter()
        formatter.locale = .autoupdatingCurrent
        // 영어는 월 이름을 줄여 씀(Nov 23 – 29, 2026). 한국어는 MMM도 「11월」이라 그대로
        formatter.dateTemplate = "yMMMd"
        return formatter.string(from: interval.start, to: endDate)
    }

    private func formatMonthlyPeriod(_ interval: DateInterval) -> String {
        let formatter = DateFormatter()
        formatter.locale = .autoupdatingCurrent
        formatter.dateFormat = DateFormatter.dateFormat(
            fromTemplate: "yMMMM",
            options: 0,
            locale: .autoupdatingCurrent
        )
        return formatter.string(from: interval.start)
    }

    private func reviewEntries(from timeline: [ReviewTimelineEntry]) -> [PeriodReportChartData.ReviewEntry] {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        fmt.timeZone = TimeZone(identifier: "Asia/Seoul")
        return timeline.map {
            .init(date: fmt.string(from: $0.date), review: $0.review, rating: $0.rating)
        }
    }

    /// 노션 영어 제목용 날짜 포맷 (폰 지역과 상관없이 영어 월 이름 고정)
    private func englishTitleFormatter(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.calendar = calendar
        f.timeZone = calendar.timeZone
        f.dateFormat = format
        return f
    }

    private func notionTitle(for period: DateInterval, type: ReportPeriod) -> String {
        switch type {
        case .weekly:
            let startComps = calendar.dateComponents([.month, .day], from: period.start)
            let lastDay    = calendar.date(byAdding: .day, value: -1, to: period.end) ?? period.end
            let endComps   = calendar.dateComponents([.month, .day], from: lastDay)
            let sm = startComps.month ?? 0
            let sd = startComps.day   ?? 0
            let em = endComps.month   ?? 0
            let ed = endComps.day     ?? 0
            // 영어 폰: "Weekly Report (Nov 30 - Dec 6)"
            if !NotionContentLanguage.isKorean {
                let f = englishTitleFormatter("MMM d")
                return "Weekly Report (\(f.string(from: period.start)) - \(f.string(from: lastDay)))"
            }
            return "주간 리포트 (\(sm)월 \(sd)일 - \(em)월 \(ed)일)"
        case .monthly:
            // 영어 폰: "Monthly Report (December 2026)"
            if !NotionContentLanguage.isKorean {
                return "Monthly Report (\(englishTitleFormatter("MMMM yyyy").string(from: period.start)))"
            }
            let comps = calendar.dateComponents([.year, .month], from: period.start)
            return "월간 리포트 (\(comps.year ?? 2026)년 \(comps.month ?? 1)월)"
        }
    }

    /// 노션 저장용 카테고리 통계는 예전 그대로: 기록 있는 카테고리만, 완료율 높은 순
    /// (화면은 설정 순서 + 기록 없음 회색까지 보이지만, 노션 본문은 바꾸지 않는다)
    private func notionCategoryStats(_ stats: [CategoryStat]) -> [PeriodReportChartData.CategoryEntry] {
        stats
            .filter(\.hasRecords)
            .sorted { $0.rate > $1.rate }
            .map { .init(name: $0.name, rate: $0.rate, completed: $0.completed, total: $0.total) }
    }
}
