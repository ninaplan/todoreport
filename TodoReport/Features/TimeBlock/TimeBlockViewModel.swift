import Foundation
import Observation

@Observable
final class TimeBlockViewModel {
    private let service = TimeBlockService.shared

    private(set) var selectedDate: Date = Calendar.current.startOfDay(for: .now)
    private(set) var entries: [TimeBlockEntry] = []
    /// `entries`가 어느 날짜 것인지. 바뀌는 순간 화면이 좌우로 슬라이드된다 (새 블록이 다 불러와진 뒤라 깜박임 없음)
    private(set) var entriesDay: Date = Calendar.current.startOfDay(for: .now)
    private(set) var snapMinutes: Int
    /// 일과 시간 (플래너별). 화면에 그릴 시간 범위이자 블록을 만들 수 있는 범위
    private(set) var dayRange: TimeBlockDayRange
    private(set) var showDayRangeEditor = false
    /// 메뉴 「카테고리 색상 보기」. 끄면 모든 블록이 흰 블록.
    private(set) var showsCategoryColor: Bool
    /// 메뉴 「블록 알림」 시작·종료 전체 스위치 (바꾸면 예약된 블록 알림을 바로 다시 맞춤)
    private(set) var isStartAlarmEnabled: Bool = TimeBlockNotificationManager.shared.isGloballyEnabled
    private(set) var isEndAlarmEnabled: Bool = TimeBlockNotificationManager.shared.isEndGloballyEnabled
    /// 메뉴 「잠금화면에 블록 표시」 (기본 켜짐). 시작 알림을 켠 블록을 잠금화면·다이내믹 아일랜드·스탠바이에 보여 줌
    private(set) var isLiveActivityEnabled: Bool = TimeBlockLiveActivityManager.shared.isEnabled
    /// 메뉴 「제안 블록 보기」. 시간이 있는 반복 할 일을 흐린 블록으로 보여 준다 (기본 켜짐)
    private(set) var showsSuggestions: Bool
    /// 제안 블록 후보 (`entriesDay` 날짜 것). 화면에는 `visibleSuggestions`로 거른 것만
    private(set) var suggestions: [TimeBlockSuggestion] = []

    // 이동 (블록 길게 누른 뒤 드래그)
    private(set) var movingBlockId: String?
    private(set) var moveDraftStartMinute: Int?
    private var moveOriginalStartMinute: Int?
    /// 겹치는 자리에 놓아 원래 자리로 돌아갈 때 증가 (진동용)
    private(set) var moveRejectedToken = 0
    /// 끄는 중 다른 블록 위에 0.5초 머물면 「묶기 준비」 — 놓으면 묶인다 (홈 화면 폴더처럼)
    let mergeDwell = DragDwellTracker()
    /// 묶기 준비가 될 때·묶었을 때 증가 (진동용)
    private(set) var mergeArmedToken = 0
    /// 지금 놓으면 묶일 블록 (카드를 부풀려 보여 줌)
    var mergeTargetBlockId: String? { mergeDwell.armedTargetId }

    // 길이 조절 (블록 아래 손잡이 드래그)
    private(set) var resizingBlockId: String?
    private(set) var resizeDraftEndMinute: Int?
    private var resizeOriginalEndMinute: Int?

    // 빈 칸 → 할 일 고르기 시트
    private(set) var pickerRequest: TimeBlockSlotRequest?
    private(set) var todoOptions: [TimeBlockTodoOption] = []
    /// 고르기 창 맨 위에 보여 줄 그날 묶음들 (투두 탭 묶음 포함)
    private(set) var bundleOptions: [TodoBundleInfo] = []
    /// 그날 이미 블록에 넣은 묶음별 블록 시간 합계 (고르기 창에서 아래로 내리고 연하게)
    private(set) var bundlePlacedMinutes: [String: Int] = [:]
    /// 묶음 편집 팝업 「＋ 할 일 추가」 목록 (그날 할 일 중 묶음에 없는 것)
    private(set) var bundleAddableTodos: [TodoBundleTodo] = []
    /// 그 중 그날 다른 블록에 이미 넣은 할 일 (흐리게)
    private(set) var bundleAddablePlacedIds: Set<String> = []

    // 블록 탭 → 시간 편집 시트
    private(set) var editingEntry: TimeBlockEntry?

    // 진행 중 블록 완료 → 「종료 시각을 지금으로 바꿀까요?」
    private(set) var showFinishEarlyAlert = false
    private(set) var finishEarlyEntry: TimeBlockEntry?
    /// 확인 창에 보여 줄 지금 시각 (창을 연 순간 기준)
    private(set) var finishEarlyTime: Date = .now

    /// 블록의 메모·「+ 메모 추가」로 팝업을 열었는지 → 메모 칸에 바로 커서
    private(set) var editorFocusesMemo = false

    /// 1분 = 몇 pt (두 손가락으로 오므리거나 벌려 바꿈, 기기에 저장). 기본 1.1 = 1시간 66pt
    private(set) var pointsPerMinute: CGFloat

    /// 「하루 한눈에 보기」 상태. 한 번 맞추고 끝나면 일과 시간을 바꿔도 예전 크기가 남아서,
    /// 상태를 기억해 두고 일과 시간·화면 높이가 바뀌면 다시 맞춘다. 핀치·「기본 크기로」를 하면 풀린다 (기기에 저장)
    private(set) var fitsDay: Bool
    /// 마지막으로 받은 보이는 높이 (일과 시간이 바뀔 때 다시 맞추는 데 씀)
    private var lastViewportHeight: CGFloat = 0

    // 오류 알림
    private(set) var showErrorAlert = false
    private(set) var errorMessage = ""

    // 무료 사용자 결제 화면
    private(set) var showPaywall = false
    private var hasConfirmedSubscription = false

    init() {
        let stored = UserDefaults.standard.integer(forKey: TimeBlockLayout.snapMinutesKey)
        snapMinutes = TimeBlockLayout.snapOptions.contains(stored) ? stored : TimeBlockLayout.defaultSnapMinutes
        let range = TimeBlockDayRangeStore.load(plannerId: PlannerService.shared.selectedPlanner?.id)
        dayRange = range
        // 범위가 새벽까지면 새벽엔 전날 화면이 오늘
        let today = range.logicalDay(for: .now)
        selectedDate = today
        entriesDay = today
        let defaults = UserDefaults.standard
        let storedScale = defaults.double(forKey: TimeBlockLayout.pointsPerMinuteKey)
        pointsPerMinute = storedScale > 0
            ? TimeBlockLayout.clampPointsPerMinute(CGFloat(storedScale))
            : TimeBlockLayout.pointsPerMinute
        fitsDay = defaults.bool(forKey: TimeBlockLayout.fitsDayKey)
        showsCategoryColor = defaults.object(forKey: TimeBlockLayout.showsCategoryColorKey) == nil
            ? true
            : defaults.bool(forKey: TimeBlockLayout.showsCategoryColorKey)
        showsSuggestions = defaults.object(forKey: TimeBlockLayout.showsSuggestionsKey) == nil
            ? true
            : defaults.bool(forKey: TimeBlockLayout.showsSuggestionsKey)
    }

    /// 길이 조절·이동 중에는 바깥 스크롤을 멈춘다
    var isDraggingBlock: Bool { resizingBlockId != nil || movingBlockId != nil }

    // MARK: - 확대·축소 (시간 높이)

    /// 핀치를 시작하면 두 손가락에 같이 걸린 블록 이동·길이 조절은 저장하지 않고 취소
    /// (끝 신호 없이 남으면 스크롤이 계속 막힌다)
    func cancelBlockDrags() {
        clearMove()
        clearResize()
    }

    /// 핀치 중에는 화면만 바꾸고, 끝나면 `commitPointsPerMinute`로 저장
    func setPointsPerMinute(_ value: CGFloat) {
        let clamped = TimeBlockLayout.clampPointsPerMinute(value)
        guard abs(clamped - pointsPerMinute) > 0.001 else { return }
        pointsPerMinute = clamped
    }

    func commitPointsPerMinute() {
        UserDefaults.standard.set(Double(pointsPerMinute), forKey: TimeBlockLayout.pointsPerMinuteKey)
    }

    /// 메뉴 「하루 한눈에 보기」: 일과 시간 전체가 화면 높이에 들어가게
    func fitDayToHeight(_ height: CGFloat) {
        if height > 0 { lastViewportHeight = height }
        setFitsDay(true)
        applyFitToDay()
    }

    /// 화면 높이가 바뀌었을 때 (처음 열 때·가로로 돌릴 때). 한눈에 보기 상태면 다시 맞춘다
    func viewportHeightDidChange(_ height: CGFloat) {
        // 스크롤할 때마다 불려서, 높이가 실제로 바뀐 때만
        guard height > 0, abs(height - lastViewportHeight) > 0.5 else { return }
        lastViewportHeight = height
        guard fitsDay else { return }
        applyFitToDay()
    }

    /// 핀치로 직접 크기를 바꾸기 시작하면 한눈에 보기 상태를 푼다 (사용자가 고른 크기를 앱이 바꾸지 않게)
    func endFitsDay() {
        setFitsDay(false)
    }

    private func setFitsDay(_ value: Bool) {
        guard fitsDay != value else { return }
        fitsDay = value
        UserDefaults.standard.set(value, forKey: TimeBlockLayout.fitsDayKey)
    }

    /// 지금 일과 시간이 마지막 보이는 높이에 들어가게
    private func applyFitToDay() {
        let usable = lastViewportHeight - TimeBlockLayout.verticalPadding * 2
        guard usable > 0, dayRange.durationMinutes > 0 else { return }
        let before = pointsPerMinute
        setPointsPerMinute(usable / CGFloat(dayRange.durationMinutes))
        guard pointsPerMinute != before else { return }
        commitPointsPerMinute()
    }

    /// 메뉴 「기본 크기로」
    func resetPointsPerMinute() {
        setFitsDay(false)
        setPointsPerMinute(TimeBlockLayout.pointsPerMinute)
        commitPointsPerMinute()
    }

    var isDefaultScale: Bool { abs(pointsPerMinute - TimeBlockLayout.pointsPerMinute) < 0.01 }

    /// 타임블록의 오늘 (일과 시간이 새벽까지면 새벽엔 전날). 투두 탭의 오늘과는 별개
    var todayDate: Date { dayRange.logicalDay(for: .now) }

    var isToday: Bool { selectedDate == todayDate }

    /// 범위와 겹치는 블록만 화면에 그린다
    var visibleEntries: [TimeBlockEntry] {
        entries.filter { dayRange.intersects(start: $0.block.startMinute, end: $0.block.endMinute) }
    }

    /// 일과 시간 밖으로 (일부라도) 나간 블록 수 → 「범위 밖 블록 N개」
    var outOfRangeCount: Int {
        entries.filter { !dayRange.contains(start: $0.block.startMinute, end: $0.block.endMinute) }.count
    }

    // MARK: - 로드

    func onAppear() async {
        // 알림 규칙 변경(메뉴 = 새 블록 기본값) 전에 만든 블록을 한 번 정리
        service.migrateAlarmFlagsIfNeeded()
        await confirmSubscriptionIfNeeded()
        await reload()
    }

    func reload() async {
        refreshDayRange()
        let day = selectedDate
        let loaded = await service.fetchEntries(for: day)
        let loadedSuggestions = await service.fetchSuggestions(for: day)
        // 빠르게 날짜를 넘기면 늦게 끝난 옛 날짜 결과가 덮어쓰지 않게
        guard day == selectedDate else { return }
        entries = loaded
        suggestions = loadedSuggestions
        entriesDay = day
        // 묶음 블록 팝업에서 할 일을 체크하면 팝업의 목록도 새 값으로 (팝업은 같은 id라 입력 중인 이름은 그대로)
        if let editing = editingEntry {
            // 묶음이 풀려 일반 블록이 됐으면 팝업을 닫는다 (팝업 칸이 묶음 기준이라).
            // 일반 블록에 할 일을 더해 묶음이 된 건 그대로 둔다 (팝업이 묶음 모양으로 새로 그려짐)
            if let fresh = loaded.first(where: { $0.id == editing.id }),
               (fresh.bundle == nil) == (editing.bundle == nil) || (editing.bundle == nil && fresh.bundle != nil) {
                if fresh != editing { editingEntry = fresh }
            } else {
                editingEntry = nil
            }
        }
    }

    /// 앱 시작 직후엔 `isPro`가 아직 false일 수 있어 1회 확인 (Pro 사용자가 잠금 화면을 잠깐 보는 것 방지)
    private func confirmSubscriptionIfNeeded() async {
        guard !hasConfirmedSubscription else { return }
        hasConfirmedSubscription = true
        guard !SubscriptionManager.shared.isPro else { return }
        await SubscriptionManager.shared.updatePurchasedProducts()
    }

    // MARK: - 날짜 이동

    func goToPreviousDay() { moveDay(by: -1) }
    func goToNextDay() { moveDay(by: 1) }

    func goToToday() {
        selectedDate = todayDate
        Task { await reload() }
    }

    func selectDate(_ date: Date) {
        let day = Calendar.current.startOfDay(for: date)
        guard day != selectedDate else { return }
        selectedDate = day
        Task { await reload() }
    }

    /// 주간 달력에서 n주 넘기기 (요일은 그대로)
    func shiftWeeks(by weeks: Int) {
        guard weeks != 0 else { return }
        moveDay(by: weeks * 7)
    }

    /// 상단 주간 달력에 보여줄 7일 (설정의 시작 요일 기준)
    var weekDays: [Date] {
        let calendar = AppCalendar.localized
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: selectedDate) else { return [selectedDate] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: interval.start) }
    }

    private func moveDay(by value: Int) {
        guard let next = Calendar.current.date(byAdding: .day, value: value, to: selectedDate) else { return }
        selectedDate = Calendar.current.startOfDay(for: next)
        Task { await reload() }
    }

    // MARK: - 일과 시간

    func openDayRangeEditor() {
        showDayRangeEditor = true
    }

    func dismissDayRangeEditor() {
        showDayRangeEditor = false
    }

    func saveDayRange(_ range: TimeBlockDayRange) {
        guard range.isValid else { return }
        TimeBlockDayRangeStore.save(range, plannerId: PlannerService.shared.selectedPlanner?.id)
        dayRange = range
        showDayRangeEditor = false
        if fitsDay { applyFitToDay() }
    }

    /// 플래너가 바뀌었을 수 있어 불러올 때마다 확인 (같으면 그대로 → 화면 다시 그리지 않음)
    private func refreshDayRange() {
        let range = TimeBlockDayRangeStore.load(plannerId: PlannerService.shared.selectedPlanner?.id)
        guard range != dayRange else { return }
        dayRange = range
        if fitsDay { applyFitToDay() }
    }

    // MARK: - 스냅 단위

    func setSnapMinutes(_ minutes: Int) {
        guard TimeBlockLayout.snapOptions.contains(minutes) else { return }
        snapMinutes = minutes
        UserDefaults.standard.set(minutes, forKey: TimeBlockLayout.snapMinutesKey)
    }

    func setEndAlarmEnabled(_ enabled: Bool) {
        isEndAlarmEnabled = enabled
        TimeBlockNotificationManager.shared.setEndGloballyEnabled(enabled)
        if enabled {
            TodoNotificationManager.shared.requestPermission()
        }
        TimeBlockService.shared.resyncAllUpcomingAlarms()
    }

    /// 켜고 끄면 지금 있는 블록 표시를 바로 다시 맞춘다 (알림과는 따로)
    func setLiveActivityEnabled(_ enabled: Bool) {
        isLiveActivityEnabled = enabled
        TimeBlockLiveActivityManager.shared.setEnabled(enabled)
        TimeBlockService.shared.resyncAllUpcomingAlarms()
    }

    func setStartAlarmEnabled(_ enabled: Bool) {
        isStartAlarmEnabled = enabled
        TimeBlockNotificationManager.shared.setGloballyEnabled(enabled)
        if enabled {
            TodoNotificationManager.shared.requestPermission()
        }
        TimeBlockService.shared.resyncAllUpcomingAlarms()
    }

    func setShowsCategoryColor(_ shows: Bool) {
        showsCategoryColor = shows
        UserDefaults.standard.set(shows, forKey: TimeBlockLayout.showsCategoryColorKey)
    }

    func setShowsSuggestions(_ shows: Bool) {
        showsSuggestions = shows
        UserDefaults.standard.set(shows, forKey: TimeBlockLayout.showsSuggestionsKey)
    }

    // MARK: - 제안 블록

    /// 길이 = 블록 단위. 일과 시간 밖이거나 진짜 블록과 조금이라도 겹치면 숨긴다.
    /// 그 할 일을 이미 블록에 넣었으면 숨긴다 (고르기 창으로 다른 시각에 넣은 경우 포함).
    /// 제안 블록끼리 겹치면 앞의 것(시각 → 이름 순, `suggestions`가 이미 이 순서)만. 나머지는 고르기 창에서 넣는다
    var visibleSuggestions: [TimeBlockSuggestion] {
        guard showsSuggestions else { return [] }
        let placedTodoIds = Set(entries.flatMap { entry in
            entry.bundle.map { $0.todos.map(\.id) } ?? [entry.block.todoId]
        })
        var shown: [TimeBlockSuggestion] = []
        for suggestion in suggestions {
            let start = suggestion.startMinute
            let end = suggestionEndMinute(for: suggestion)
            guard dayRange.contains(start: start, end: end) else { continue }
            if let todoId = suggestion.todoId, placedTodoIds.contains(todoId) { continue }
            if entries.contains(where: { $0.block.overlaps(start: start, end: end) }) { continue }
            let overlapsShown = shown.contains {
                start < suggestionEndMinute(for: $0) && end > $0.startMinute
            }
            if overlapsShown { continue }
            shown.append(suggestion)
        }
        return shown
    }

    func suggestionEndMinute(for suggestion: TimeBlockSuggestion) -> Int {
        suggestion.startMinute + snapMinutes
    }

    /// 오늘·지난 날 → 바로 진짜 블록. 미래(예정) → 그날 할 일 하나만 만들고 블록에 넣는다
    func tapSuggestion(_ suggestion: TimeBlockSuggestion) {
        guard let todoId = suggestion.todoId else {
            Task { await createFutureBlock(from: suggestion) }
            return
        }
        do {
            try service.createBlock(
                todoId: todoId,
                day: entriesDay,
                startMinute: suggestion.startMinute,
                endMinute: suggestionEndMinute(for: suggestion)
            )
            Task { await reload() }
        } catch {
            presentError(error)
        }
    }

    /// 미래 제안 블록: 반복 할 일을 그날 하나만 만든 뒤(`createFutureOccurrence`, 사이 날짜는 그대로 예정) 블록으로
    private func createFutureBlock(from suggestion: TimeBlockSuggestion) async {
        let day = entriesDay
        do {
            guard let todo = try await RecurringTodoManager.shared.createFutureOccurrence(
                seriesId: suggestion.id,
                on: day
            ) else {
                await reload()
                return
            }
            try service.createBlock(
                todoId: todo.id,
                day: day,
                startMinute: suggestion.startMinute,
                endMinute: suggestionEndMinute(for: suggestion)
            )
        } catch {
            presentError(error)
        }
        await reload()
    }

    // MARK: - 빈 칸 탭 → 고르기

    func requestSlot(atMinute minute: Int) {
        guard let range = freeRange(startingNear: minute) else { return }
        pickerRequest = TimeBlockSlotRequest(day: selectedDate, startMinute: range.start, endMinute: range.end)
        todoOptions = []
        bundleOptions = service.fetchBundleOptions(for: selectedDate)
        bundlePlacedMinutes = service.placedMinutesByBundle(for: selectedDate)
        Task { todoOptions = await service.fetchTodoOptions(for: selectedDate) }
    }

    func dismissPicker() {
        pickerRequest = nil
        todoOptions = []
        bundleOptions = []
        bundlePlacedMinutes = [:]
    }

    func placeTodo(_ option: TimeBlockTodoOption) {
        guard let request = pickerRequest else { return }
        do {
            try service.createBlock(
                todoId: option.id,
                day: request.day,
                startMinute: request.startMinute,
                endMinute: request.endMinute
            )
            dismissPicker()
            Task { await reload() }
        } catch {
            presentError(error)
        }
    }

    /// 고르기 창 「묶음 블록 만들기」 → 고른 할 일들로 묶음을 만들어(투두 탭에도 생김) 블록에
    func createBundleInSlot(todoIds: [String]) {
        guard let request = pickerRequest else { return }
        do {
            try service.createBundleBlock(
                todoIds: todoIds,
                day: request.day,
                startMinute: request.startMinute,
                endMinute: request.endMinute
            )
            dismissPicker()
            Task { await reload() }
        } catch {
            presentError(error)
        }
    }

    /// 고르기 창 맨 위 묶음 → 그 묶음을 블록에
    func placeBundle(_ bundle: TodoBundleInfo) {
        guard let request = pickerRequest else { return }
        do {
            try service.placeBundle(
                bundleId: bundle.id,
                day: request.day,
                startMinute: request.startMinute,
                endMinute: request.endMinute
            )
            dismissPicker()
            Task { await reload() }
        } catch {
            presentError(error)
        }
    }

    func createTodoInSlot(title: String) {
        guard let request = pickerRequest else { return }
        Task {
            do {
                try await service.createTodoAndBlock(
                    title: title,
                    day: request.day,
                    startMinute: request.startMinute,
                    endMinute: request.endMinute
                )
                dismissPicker()
                await reload()
            } catch {
                presentError(error)
            }
        }
    }

    /// 누른 위치를 스냅 단위로 내림 → 앞 블록 끝·다음 블록 시작 사이로 맞춘 빈 구간
    private func freeRange(startingNear minute: Int) -> (start: Int, end: Int)? {
        var start = dayRange.clamp(TimeBlockLayout.snapDown(minute, unit: snapMinutes))
        // 블록 위를 누른 경우는 블록 자체가 탭을 받으므로 여기서는 무시
        if entries.contains(where: { $0.block.startMinute <= minute && minute < $0.block.endMinute }) {
            return nil
        }
        if let previous = entries.last(where: { $0.block.startMinute <= start && $0.block.endMinute > start }) {
            start = previous.block.endMinute
        }
        let limit = entries
            .map(\.block.startMinute)
            .filter { $0 >= start }
            .min() ?? dayRange.endMinute
        let duration = max(TimeBlockLayout.defaultDurationMinutes, snapMinutes)
        let end = min(start + duration, limit, dayRange.endMinute)
        guard end - start >= 5 else { return nil }
        return (start, end)
    }

    // MARK: - 길이 조절

    func beginResize(_ entry: TimeBlockEntry) {
        guard resizingBlockId == nil, movingBlockId == nil else { return }
        resizingBlockId = entry.id
        resizeOriginalEndMinute = entry.block.endMinute
        resizeDraftEndMinute = entry.block.endMinute
    }

    func updateResize(translationHeight: CGFloat) {
        guard let id = resizingBlockId,
              let original = resizeOriginalEndMinute,
              let entry = entries.first(where: { $0.id == id }) else { return }
        let deltaMinutes = Int((translationHeight / pointsPerMinute).rounded())
        let snapped = TimeBlockLayout.snapNearest(original + deltaMinutes, unit: snapMinutes)
        let minimumEnd = entry.block.startMinute + min(snapMinutes, 15)
        let maximumEnd = min(nextBlockStart(after: entry) ?? dayRange.endMinute, dayRange.endMinute)
        resizeDraftEndMinute = min(max(snapped, minimumEnd), maximumEnd)
    }

    func endResize() {
        guard let id = resizingBlockId,
              let newEnd = resizeDraftEndMinute,
              let entry = entries.first(where: { $0.id == id }) else {
            clearResize()
            return
        }
        defer { clearResize() }
        guard newEnd != entry.block.endMinute else { return }
        do {
            try service.updateBlockTime(id: id, startMinute: entry.block.startMinute, endMinute: newEnd)
            applyLocalTime(id: id, start: entry.block.startMinute, end: newEnd)
            registerUndoForTimeChange(entry)
        } catch {
            presentError(error)
        }
    }

    /// 드래그 중 화면에 쓸 시작 분 (이동 중이 아니면 원래 값)
    func displayStartMinute(for entry: TimeBlockEntry) -> Int {
        if entry.id == movingBlockId, let draft = moveDraftStartMinute { return draft }
        return entry.block.startMinute
    }

    /// 드래그 중 화면에 쓸 끝 분 (길이 조절·이동 중이 아니면 원래 값)
    func displayEndMinute(for entry: TimeBlockEntry) -> Int {
        if entry.id == resizingBlockId, let draft = resizeDraftEndMinute { return draft }
        if entry.id == movingBlockId, let draft = moveDraftStartMinute {
            return draft + entry.block.durationMinutes
        }
        return entry.block.endMinute
    }

    // MARK: - 이동 (길게 누른 뒤 드래그)

    func beginMove(_ entry: TimeBlockEntry) {
        // 이전 이동이 끝 신호 없이 남아 있으면(블록이 떠 있는 채로 멈춤) 먼저 정리
        if movingBlockId != nil { clearMove() }
        guard resizingBlockId == nil else { return }
        movingBlockId = entry.id
        moveOriginalStartMinute = entry.block.startMinute
        moveDraftStartMinute = entry.block.startMinute
        mergeDwell.reset()
        mergeDwell.onArmed = { [weak self] in self?.mergeArmedToken += 1 }
    }

    /// 다른 블록 위로 지나갈 수는 있다. 겹침 검사는 놓을 때만 한다.
    func updateMove(translationHeight: CGFloat) {
        guard let id = movingBlockId,
              let original = moveOriginalStartMinute,
              let entry = entries.first(where: { $0.id == id }) else { return }
        let deltaMinutes = Int((translationHeight / pointsPerMinute).rounded())
        let snapped = TimeBlockLayout.snapNearest(original + deltaMinutes, unit: snapMinutes)
        // 일과 시간 안에서만 움직인다
        let earliestStart = dayRange.startMinute
        let latestStart = max(dayRange.endMinute - entry.block.durationMinutes, earliestStart)
        moveDraftStartMinute = min(max(snapped, earliestStart), latestStart)
        // 손가락 자리(끌던 블록 가운데)가 다른 블록 안이면 머문 시간을 잰다 (스냅 전 값으로 — 손가락을 그대로 따라가게)
        let fingerMinute = original + deltaMinutes + entry.block.durationMinutes / 2
        let hovered = entries.first {
            $0.id != id && $0.block.startMinute <= fingerMinute && fingerMinute < $0.block.endMinute
        }
        mergeDwell.hover(hovered?.id)
    }

    func endMove() {
        guard let id = movingBlockId,
              let newStart = moveDraftStartMinute,
              let entry = entries.first(where: { $0.id == id }) else {
            clearMove()
            return
        }
        // 다른 블록 위에 머문 채 놓음 → 묶기 (자리는 그대로)
        if let targetId = mergeDwell.armedTargetId,
           let target = entries.first(where: { $0.id == targetId }) {
            clearMove()
            mergeBlocks(dragged: entry, into: target)
            return
        }
        let newEnd = newStart + entry.block.durationMinutes
        guard newStart != entry.block.startMinute else {
            clearMove()
            return
        }
        let overlapsOther = entries.contains {
            $0.id != id && $0.block.overlaps(start: newStart, end: newEnd)
        }
        guard !overlapsOther else {
            moveRejectedToken += 1
            clearMove()
            return
        }
        do {
            try service.updateBlockTime(id: id, startMinute: newStart, endMinute: newEnd)
            applyLocalTime(id: id, start: newStart, end: newEnd)
            registerUndoForTimeChange(entry)
        } catch {
            presentError(error)
        }
        clearMove()
    }

    private func clearMove() {
        movingBlockId = nil
        moveDraftStartMinute = nil
        moveOriginalStartMinute = nil
        mergeDwell.reset()
    }

    /// 블록 위에 블록을 놓아 묶기. 대상 블록 자리에 묶음 블록, 끌던 블록은 사라짐. 배너·흔들기로 되돌림
    private func mergeBlocks(dragged: TimeBlockEntry, into target: TimeBlockEntry) {
        do {
            guard let record = try service.mergeBlocks(draggedId: dragged.id, targetId: target.id) else {
                moveRejectedToken += 1
                return
            }
            mergeArmedToken += 1
            AppUndoCenter.shared.register(
                confirmTitle: String(localized: "'\(dragged.title)' 묶기를 되돌릴까요?"),
                bannerMessage: String(localized: "'\(target.title)'에 묶었어요."),
                bannerScope: .timeBlock
            ) { [weak self] in
                do {
                    try TimeBlockService.shared.undoMerge(record)
                } catch {
                    self?.presentError(error)
                }
                await self?.reload()
            }
        } catch {
            presentError(error)
        }
        Task { await reload() }
    }

    private func clearResize() {
        resizingBlockId = nil
        resizeDraftEndMinute = nil
        resizeOriginalEndMinute = nil
    }

    private func nextBlockStart(after entry: TimeBlockEntry) -> Int? {
        entries
            .filter { $0.id != entry.id && $0.block.startMinute >= entry.block.endMinute }
            .map(\.block.startMinute)
            .min()
    }

    private func applyLocalTime(id: String, start: Int, end: Int) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        let old = entries[index]
        var block = old.block
        block.startMinute = start
        block.endMinute = end
        entries[index] = TimeBlockEntry(
            block: block,
            title: old.title,
            isCompleted: old.isCompleted,
            categoryColorHex: old.categoryColorHex,
            categoryIcon: old.categoryIcon,
            categoryId: old.categoryId,
            memo: old.memo,
            recurrenceId: old.recurrenceId,
            bundle: old.bundle
        )
    }

    // MARK: - 완료 (블록 체크 원)

    /// 끝난 뒤 이 시간 안에 체크하면 「종료 시각을 지금으로」를 묻는다 (그보다 늦으면 깜빡한 것으로 보고 계획대로)
    private static let lateFinishAskLimit: TimeInterval = 3 * 60 * 60

    func toggleCompletion(_ entry: TimeBlockEntry) {
        // 진행 중에 완료 = 일찍 끝냄, 끝난 뒤 3시간 안에 완료 = 늦게 끝냄 → 종료를 지금으로 바꿀지 묻는다
        let now = Date.now
        if entry.status(now: now) == .current || isLateFinish(entry, now: now) {
            finishEarlyEntry = entry
            finishEarlyTime = now
            showFinishEarlyAlert = true
            return
        }
        completeBlock(entry)
    }

    /// 「지금으로 바꾸기」 창이 블록을 늘리는 경우인지 (창 설명 문구용)
    var isFinishingLate: Bool {
        guard let entry = finishEarlyEntry else { return false }
        return finishEarlyTime > TimeBlockLayout.date(day: entry.block.day, minute: entry.block.endMinute)
    }

    private func isLateFinish(_ entry: TimeBlockEntry, now: Date) -> Bool {
        guard entry.status(now: now) == .missed else { return false }
        let end = TimeBlockLayout.date(day: entry.block.day, minute: entry.block.endMinute)
        // 분 단위로 늘어나야 의미 있음 (끝난 그 분에 체크하면 계획대로)
        return now.timeIntervalSince(end) >= 60 && now.timeIntervalSince(end) <= Self.lateFinishAskLimit
    }

    /// 「지금으로 바꾸기」: 종료를 지금(분 단위)으로 줄이거나 늘리고 완료. 늘려서 뒤 블록을 밀었으면 흔들어 되돌리기
    func confirmFinishEarly() {
        guard let entry = finishEarlyEntry else { return }
        let now = finishEarlyTime
        clearFinishEarly()
        Task {
            do {
                let changes = try await service.finishBlockEarly(blockId: entry.id, now: now)
                if changes.count > 1 {
                    registerUndoForPush(changes, title: entry.title)
                }
                await reload()
            } catch {
                presentError(error)
            }
        }
    }

    // MARK: - 블록 팝업 「지금 시작」·「지금 끝내기」

    /// 「지금 시작」을 보일지: 오늘 블록, 완료 전, 이미 시작을 누른 진행 중 블록이 아님 (시각 제한 없음 — 니나 결정)
    func canStartNow(_ entry: TimeBlockEntry, now: Date = .now) -> Bool {
        guard !entry.isCompleted, Calendar.current.isDate(entry.block.day, inSameDayAs: now) else { return false }
        let nowMinute = TimeBlockLayout.minutesSince(day: entry.block.day, until: now)
        guard nowMinute != entry.block.startMinute else { return false }
        if entry.status(now: now) == .current, TimeBlockStartConfirmStore.contains(entry.id) { return false }
        return true
    }

    /// 「지금 끝내기」를 보일지: 체크 원이 「지금으로 바꾸기」를 묻는 때와 같음 (진행 중, 끝난 뒤 3시간 안)
    func canFinishNow(_ entry: TimeBlockEntry, now: Date = .now) -> Bool {
        entry.status(now: now) == .current || isLateFinish(entry, now: now)
    }

    /// 「지금 시작」: 고치던 내용 먼저 저장 → 시작을 지금으로(길이 그대로, 겹치는 뒤 블록은 밂) → 팝업 닫기. 흔들어 되돌리기
    func startEditingBlockNow(pending: TimeBlockEditResult?) {
        guard let entry = editingEntry else { return }
        let now = Date.now
        Task {
            if let pending { await applyPendingEditForAction(pending, to: entry) }
            do {
                let changes = try service.startBlockNow(blockId: entry.id, now: now)
                dismissEditor()
                if !changes.isEmpty {
                    registerUndoForPush(changes, title: entry.title)
                }
            } catch {
                presentError(error)
            }
            await reload()
        }
    }

    /// 「지금 끝내기」: 체크 원의 「지금으로 바꾸기」와 같음 (버튼이 곧 확인이라 창은 안 띄움)
    func finishEditingBlockNow(pending: TimeBlockEditResult?) {
        guard let entry = editingEntry else { return }
        let now = Date.now
        Task {
            if let pending { await applyPendingEditForAction(pending, to: entry) }
            do {
                let changes = try await service.finishBlockEarly(blockId: entry.id, now: now)
                dismissEditor()
                if changes.count > 1 {
                    registerUndoForPush(changes, title: entry.title)
                }
            } catch {
                presentError(error)
            }
            await reload()
        }
    }

    /// 버튼 동작 전에 팝업에서 고치던 내용 저장. 묶음은 이름·카테고리가 묶음 것
    private func applyPendingEditForAction(_ result: TimeBlockEditResult, to entry: TimeBlockEntry) async {
        guard entry.bundle != nil else {
            await applyPendingEdit(result, to: entry)
            return
        }
        let startMinute = dayRange.pageMinute(of: result.start)
        let endMinute = dayRange.pageEndMinute(of: result.end, start: startMinute)
        do {
            if endMinute > startMinute,
               startMinute != entry.block.startMinute || endMinute != entry.block.endMinute {
                try service.updateBlockTime(id: entry.id, startMinute: startMinute, endMinute: endMinute)
            }
            if result.startAlarm != entry.block.alarmEnabled || result.endAlarm != entry.block.endAlarmEnabled {
                try service.setAlarms(id: entry.id, startEnabled: result.startAlarm, endEnabled: result.endAlarm)
            }
            try service.updateBundleDetails(blockId: entry.id, title: result.title, categoryId: result.categoryId)
        } catch {
            presentError(error)
        }
    }

    /// 「그대로 두기」: 길이는 그대로 두고 완료만
    func cancelFinishEarly() {
        guard let entry = finishEarlyEntry else {
            clearFinishEarly()
            return
        }
        clearFinishEarly()
        completeBlock(entry)
    }

    /// 창이 닫힐 때 (버튼 동작과 순서가 바뀌어도 안전하게 창만 닫고, 고른 블록은 버튼 동작이 쓰고 비운다)
    func dismissFinishEarlyAlert() {
        showFinishEarlyAlert = false
    }

    private func clearFinishEarly() {
        showFinishEarlyAlert = false
        finishEarlyEntry = nil
    }

    private func completeBlock(_ entry: TimeBlockEntry) {
        Task {
            do {
                try await service.toggleBlockCompletion(blockId: entry.id)
                await reload()
            } catch {
                presentError(error)
            }
        }
    }

    /// 묶음 블록 안 할 일 하나 체크 (카드·편집 팝업)
    func toggleBundleTodo(_ entry: TimeBlockEntry, todoId: String) {
        Task {
            do {
                try await service.toggleBundleTodo(blockId: entry.id, todoId: todoId)
            } catch {
                presentError(error)
            }
            await reload()
        }
    }

    // MARK: - 묶음 블록 할 일 추가·빼기 (편집 팝업, 묶음 자체가 바뀜 → 투두 탭에도)

    func loadBundleAddableTodos() {
        guard let entry = editingEntry else { return }
        Task {
            if entry.bundle != nil {
                bundleAddableTodos = await service.fetchAddableTodos(blockId: entry.id)
            } else {
                bundleAddableTodos = await service.fetchAddableTodos(forSingleBlockId: entry.id)
            }
            bundleAddablePlacedIds = service.placedTodoIds(day: entry.block.day, excludingBlockId: entry.id)
        }
    }

    // MARK: - 일반 블록에 할 일 더해 묶기 (편집 팝업 「할 일 추가」)

    /// 묶음으로 바뀐 뒤 새로 그린 팝업에서 「할 일 추가」를 펼친 채로 (이어서 더 넣기 쉽게)
    private(set) var editorShowsBundleAdd = false

    /// 고르던 할 일을 더해 묶음 블록으로. 팝업에서 고치던 내용(`pending`)은 먼저 저장한다 (묶으면 팝업을 새로 그려서)
    func addTodoToEditingSingleBlock(todoId: String, pending: TimeBlockEditResult?) {
        guard let entry = editingEntry, entry.bundle == nil else { return }
        Task {
            if let pending { await applyPendingEdit(pending, to: entry) }
            do {
                if try service.addTodoToSingleBlock(blockId: entry.id, todoId: todoId) {
                    editorShowsBundleAdd = true
                }
            } catch {
                presentError(error)
            }
            await reload()
            loadBundleAddableTodos()
        }
    }

    func addNewTodoToEditingSingleBlock(title: String, pending: TimeBlockEditResult?) {
        guard let entry = editingEntry, entry.bundle == nil else { return }
        Task {
            if let pending { await applyPendingEdit(pending, to: entry) }
            do {
                if try await service.addNewTodoToSingleBlock(blockId: entry.id, title: title) {
                    editorShowsBundleAdd = true
                }
            } catch {
                presentError(error)
            }
            await reload()
            loadBundleAddableTodos()
        }
    }

    /// 팝업을 닫지 않고 고치던 시각·알림·할 일 이름·카테고리·메모만 저장 (✓ 저장과 같은 함수들)
    private func applyPendingEdit(_ result: TimeBlockEditResult, to entry: TimeBlockEntry) async {
        let startMinute = dayRange.pageMinute(of: result.start)
        let endMinute = dayRange.pageEndMinute(of: result.end, start: startMinute)
        do {
            if endMinute > startMinute,
               startMinute != entry.block.startMinute || endMinute != entry.block.endMinute {
                try service.updateBlockTime(id: entry.id, startMinute: startMinute, endMinute: endMinute)
            }
            if result.startAlarm != entry.block.alarmEnabled || result.endAlarm != entry.block.endAlarmEnabled {
                try service.setAlarms(id: entry.id, startEnabled: result.startAlarm, endEnabled: result.endAlarm)
            }
            try await service.updateTodoDetails(
                todoId: entry.block.todoId,
                title: result.title,
                categoryId: result.categoryId,
                memo: result.memo
            )
        } catch {
            presentError(error)
        }
    }

    func addTodoToEditingBundle(todoId: String) {
        guard let entry = editingEntry else { return }
        do {
            try service.addTodoToBundle(blockId: entry.id, todoId: todoId)
        } catch {
            presentError(error)
        }
        bundleAddableTodos.removeAll { $0.id == todoId }
        Task { await reload() }
    }

    func addNewTodoToEditingBundle(title: String) {
        guard let entry = editingEntry else { return }
        Task {
            do {
                try await service.addNewTodoToBundle(blockId: entry.id, title: title)
            } catch {
                presentError(error)
            }
            await reload()
        }
    }

    func removeTodoFromEditingBundle(todoId: String) {
        guard let entry = editingEntry else { return }
        do {
            try service.removeTodoFromBundle(blockId: entry.id, todoId: todoId)
        } catch {
            presentError(error)
        }
        Task {
            await reload()
            bundleAddableTodos = await service.fetchAddableTodos(blockId: entry.id)
            bundleAddablePlacedIds = service.placedTodoIds(day: entry.block.day, excludingBlockId: entry.id)
        }
    }

    // MARK: - 편집 시트

    func openEditor(_ entry: TimeBlockEntry, focusesMemo: Bool = false) {
        editorFocusesMemo = focusesMemo
        editorShowsBundleAdd = false
        bundleAddableTodos = []
        editingEntry = entry
    }

    /// 편집 팝업의 카테고리 목록 (이 플래너의 보이는 카테고리 + 지금 할 일의 카테고리가 숨김이면 그것도)
    var editableCategories: [Category] {
        let service = CategoryService.shared
        var list = service.activeCategories
        if let currentId = editingEntry?.categoryId,
           !list.contains(where: { $0.id == currentId }),
           let current = service.store.first(where: { $0.id == currentId }) {
            list.append(current)
        }
        return list
    }

    func dismissEditor() {
        editingEntry = nil
        bundleAddableTodos = []
    }

    func saveEdit(_ result: TimeBlockEditResult) {
        guard let entry = editingEntry else { return }
        // 시각만 보고 일과 시간 화면의 분으로 바꾼다 (범위가 새벽까지면 01:00 = 다음 날 01:00)
        let startMinute = dayRange.pageMinute(of: result.start)
        let endMinute = dayRange.pageEndMinute(of: result.end, start: startMinute)
        do {
            try service.updateBlockTime(id: entry.id, startMinute: startMinute, endMinute: endMinute)
            try service.setAlarms(id: entry.id, startEnabled: result.startAlarm, endEnabled: result.endAlarm)
            dismissEditor()
        } catch {
            presentError(error)
            return
        }
        if entry.bundle != nil {
            // 묶음은 이름·카테고리가 묶음 것 (할 일은 그대로)
            do {
                try service.updateBundleDetails(blockId: entry.id, title: result.title, categoryId: result.categoryId)
            } catch {
                presentError(error)
            }
            Task { await reload() }
            return
        }
        let oldMemo = (entry.memo ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let todoChanged = result.title != entry.title
            || result.categoryId != entry.categoryId
            || result.memo != oldMemo
        let todoId = entry.block.todoId
        Task {
            if todoChanged {
                do {
                    try await service.updateTodoDetails(
                        todoId: todoId,
                        title: result.title,
                        categoryId: result.categoryId,
                        memo: result.memo
                    )
                } catch {
                    presentError(error)
                }
            }
            await reload()
        }
    }

    func deleteEditingBlock() {
        guard let entry = editingEntry else { return }
        let snapshot = service.blockSnapshot(id: entry.id)
        do {
            try service.deleteBlock(id: entry.id)
            dismissEditor()
            entries.removeAll { $0.id == entry.id }
            if let snapshot {
                registerUndoForBlockDelete(snapshot, title: entry.title)
            }
        } catch {
            presentError(error)
        }
    }

    /// 팝업 「할 일까지 삭제」
    func deleteEditingTodo(_ scope: TimeBlockTodoDeleteScope) {
        guard let entry = editingEntry else { return }
        let todoId = entry.block.todoId
        if let todo = TodoService.shared.todoSnapshot(id: todoId) {
            if scope == .allFuture, let seriesId = todo.recurrenceId, let date = todo.date {
                registerUndoForSeriesDelete(seriesId: seriesId, from: date, title: todo.title)
            } else {
                registerUndoForTodoDelete(todo, blocks: service.blockSnapshots(ofTodo: todoId))
            }
        }
        dismissEditor()
        entries.removeAll { $0.block.todoId == todoId }
        Task {
            do {
                try await service.deleteTodo(todoId: todoId, scope: scope)
            } catch {
                presentError(error)
            }
            await reload()
        }
    }

    // MARK: - 실행 취소

    /// 크기 조절·이동 → 바꾸기 전 시각으로 (흔들기만, 삭제가 아니라 배너 없음). 알림도 `updateBlockTime`이 다시 맞춘다
    private func registerUndoForTimeChange(_ before: TimeBlockEntry) {
        let id = before.id
        let start = before.block.startMinute
        let end = before.block.endMinute
        AppUndoCenter.shared.register(
            confirmTitle: String(localized: "'\(before.title)' 블록 시간을 원래대로 되돌릴까요?")
        ) { [weak self] in
            do {
                try TimeBlockService.shared.updateBlockTime(id: id, startMinute: start, endMinute: end)
            } catch {
                self?.presentError(error)
            }
            await self?.reload()
        }
    }

    /// 늦게 끝내 뒤 블록을 민 것 → 모든 블록 시각을 이전으로 (완료 체크는 그대로)
    private func registerUndoForPush(_ changes: [TimeBlockTimeChange], title: String) {
        AppUndoCenter.shared.register(
            confirmTitle: String(localized: "'\(title)' 블록 시간을 원래대로 되돌릴까요?")
        ) { [weak self] in
            do {
                try TimeBlockService.shared.restoreBlockTimes(changes)
            } catch {
                self?.presentError(error)
            }
            await self?.reload()
        }
    }

    private func registerUndoForBlockDelete(_ snapshot: TimeBlockSnapshot, title: String) {
        AppUndoCenter.shared.register(
            confirmTitle: String(localized: "'\(title)' 블록 삭제를 되돌릴까요?"),
            bannerMessage: String(localized: "블록을 삭제했어요."),
            bannerScope: .timeBlock
        ) { [weak self] in
            do {
                try TimeBlockService.shared.restoreBlocks([snapshot])
            } catch {
                self?.presentError(error)
            }
            await self?.reload()
        }
    }

    /// 「이후 반복 모두 삭제」 — 반복 끝 날짜와 지워질 할 일들, 그 할 일들의 블록을 남겨 둔다
    private func registerUndoForSeriesDelete(seriesId: String, from date: Date, title: String) {
        guard let snapshot = RecurringTodoManager.shared.capSnapshot(seriesId: seriesId, from: date) else { return }
        let blocks = snapshot.todos.flatMap { service.blockSnapshots(ofTodo: $0.id) }
        AppUndoCenter.shared.register(
            confirmTitle: String(localized: "'\(title)' 이후 반복 삭제를 되돌릴까요?"),
            bannerMessage: String(localized: "할 일을 삭제했어요."),
            bannerScope: .timeBlock
        ) { [weak self] in
            await TimeBlockService.shared.restoreSeriesDelete(snapshot, blocks: blocks)
            await self?.reload()
        }
    }

    private func registerUndoForTodoDelete(_ todo: Todo, blocks: [TimeBlockSnapshot]) {
        AppUndoCenter.shared.register(
            confirmTitle: String(localized: "'\(todo.title)' 삭제를 되돌릴까요?"),
            bannerMessage: String(localized: "할 일을 삭제했어요."),
            bannerScope: .timeBlock
        ) { [weak self] in
            do {
                try await TimeBlockService.shared.restoreDeletedTodo(todo, blocks: blocks)
            } catch {
                self?.presentError(error)
            }
            await self?.reload()
        }
    }

    // MARK: - 결제 화면

    func requestPaywall() {
        showPaywall = true
    }

    func dismissPaywall() {
        showPaywall = false
    }

    // MARK: - 오류 알림

    func dismissErrorAlert() {
        showErrorAlert = false
        errorMessage = ""
    }

    private func presentError(_ error: Error) {
        if let bundleError = error as? TodoBundleError {
            errorMessage = bundleError == .readOnlyPlanner
                ? String(localized: "읽기 전용 플래너에는 할 일을 추가할 수 없어요.")
                : String(localized: "저장하지 못했어요. 다시 시도해 주세요.")
            showErrorAlert = true
            return
        }
        switch error as? TimeBlockError {
        case .overlap?:
            errorMessage = String(localized: "다른 블록과 시간이 겹쳐요.")
        case .invalidRange?:
            errorMessage = String(localized: "끝나는 시각은 시작 시각보다 늦어야 해요.")
        case .readOnlyPlanner?:
            errorMessage = String(localized: "읽기 전용 플래너에는 할 일을 추가할 수 없어요.")
        case .saveFailed?, nil:
            errorMessage = String(localized: "저장하지 못했어요. 다시 시도해 주세요.")
        }
        showErrorAlert = true
    }
}
