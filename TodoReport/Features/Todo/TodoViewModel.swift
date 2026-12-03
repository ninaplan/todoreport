import Foundation
import SwiftUI

@Observable
final class TodoViewModel {
    private(set) var todos: [Todo] = []
    private(set) var isLoading: Bool = false

    var plannerName: String { PlannerService.shared.selectedPlanner?.name ?? "내 플래너" }
    var isViewOptionsVisible: Bool = false
    var hideCompleted: Bool = UserDefaults.standard.bool(forKey: "todoHideCompleted") {
        didSet {
            AppGroupUserDefaults.setTodoHideCompleted(hideCompleted)
            updateWidget()
        }
    }
    var showMemo: Bool = UserDefaults.standard.bool(forKey: "todoShowMemo") {
        didSet { UserDefaults.standard.set(showMemo, forKey: "todoShowMemo") }
    }
    var showScheduledTime: Bool = {
        let defaults = UserDefaults.standard
        if defaults.object(forKey: "todoShowScheduledTime") == nil {
            return true
        }
        return defaults.bool(forKey: "todoShowScheduledTime")
    }() {
        didSet { UserDefaults.standard.set(showScheduledTime, forKey: "todoShowScheduledTime") }
    }
    var showCategoryChipIcon: Bool = UserDefaults.standard.bool(forKey: "todoShowCategoryChipIcon") {
        didSet { UserDefaults.standard.set(showCategoryChipIcon, forKey: "todoShowCategoryChipIcon") }
    }
    /// 실제 카테고리 UUID와 겹치지 않는 필터 전용 값.
    static let uncategorizedFilterId: String = "__uncategorized__"
    /// 「필터 기억하기」. 켜면 플래너별 필터를 UserDefaults에 남긴다. 위젯 App Group에는 넣지 않는다.
    private static let keepCategoryFilterKey = "todoKeepCategoryFilter"
    /// JSON `[plannerId: [categoryId]]`. 값은 로컬 `Category.id`.
    private static let categoryFilterByPlannerKey = "todoCategoryFilterByPlanner"
    private(set) var keepsCategoryFilter: Bool = false
    private(set) var selectedCategoryFilter: Set<String> = []  // 비어 있으면 전체
    /// 칩 탭으로 들어가는 임시 보기. nil이면 필터 모드. `selectedCategoryFilter`는 바꾸지 않는다.
    private(set) var peekCategoryId: String? = nil
    /// 검색에서 들어온 항목이 숨김(완료/카테고리 필터)이어도 잠깐 목록에 보이게 한다.
    private(set) var navigationRevealTodoId: String?
    /// 미래 날짜의 반복 할 일 미리보기 (저장 안 함). 오늘·과거는 빈 배열
    private(set) var recurringPreviews: [RecurringOccurrencePreview] = []
    /// 미리보기를 탭했을 때 안내
    private(set) var showRecurringPreviewInfo = false
    /// 목록이 실제로 불러와진 날짜. 바뀌는 순간 목록이 좌우로 슬라이드된다 (불러온 뒤라 깜박임 없음)
    private(set) var loadedDay: Date?
    /// 날짜가 바뀌는 순간 바뀌는 슬라이드 신호. 목록과 같은 순간에 바뀌어야
    /// 새로 생기는 할 일 줄도 처음부터 슬라이드를 탄다 (View에서 onChange로 바꾸면 한 박자 늦음)
    private(set) var daySlide = DaySlide.initial

    var selectedDate: Date = .now {
        didSet {
            // 목록은 이미 불러온 다른 날 할 일을 바로 보여 줄 수 있어서, 날짜가 바뀌는 그 순간 슬라이드 신호를 낸다
            let calendar = Calendar.current
            if !calendar.isDate(oldValue, inSameDayAs: selectedDate) {
                daySlide = daySlide.next(forward: selectedDate > oldValue)
            }
            Task {
                await RecurringTodoManager.shared.materializeThrough(date: selectedDate)
                await fetchLocalTodos()
            }
        }
    }

    private let service = TodoService.shared
    private let categoryService = CategoryService.shared
    @ObservationIgnored private var localFetchTask: Task<Void, Never>?
    @ObservationIgnored private var notionSyncTask: Task<Void, Never>?
    @ObservationIgnored private var dateSyncDebounceTask: Task<Void, Never>?
    @ObservationIgnored private var isHandlingForegroundRefresh = false
    @ObservationIgnored private var isFirstLaunch: Bool = true
    /// 구독 조회가 한 번 끝난 뒤. 그 전에는 원본 필터를 그대로 보여 준다.
    private(set) var hasConfirmedSubscriptionForFilter = false
    /// 메모리 필터가 어느 플래너 것인지. 전환 직후 이전 집합이 새 플래너 키에 쓰이지 않게 한다.
    @ObservationIgnored private var categoryFilterPlannerId: String?
    @ObservationIgnored private static let dateSyncDebounceNanoseconds: UInt64 = 350_000_000

    init() {
        let keep = UserDefaults.standard.bool(forKey: Self.keepCategoryFilterKey)
        keepsCategoryFilter = keep
        categoryFilterPlannerId = PlannerService.shared.selectedPlanner?.id
        guard keep else { return }
        selectedCategoryFilter = Self.storedFilter(for: categoryFilterPlannerId)
    }

    var isCurrentPlannerReadOnly: Bool {
        PlannerService.shared.selectedPlanner?.isReadOnly ?? false
    }

    var showReadOnlyAlert: Bool = false
    var showCategoryFilterPaywall: Bool = false

    var showDatePicker: Bool = false
    private(set) var isNotionSyncing: Bool = false
    private(set) var isAwaitingInitialNotionLoad: Bool = false
    /// 마지막 Notion 일별 pull 결과. `nil`이면 아직 기록된 pull 없음, `false`면 실패.
    private(set) var lastNotionPullSucceeded: Bool?

    var showDeleteAlert: Bool = false
    private(set) var pendingDeleteTodo: Todo? = nil

    var showRecurringEditAlert: Bool = false
    /// 지난 할 일에서 반복 주기 변경·반복 해제를 막았을 때 안내
    var showPastRecurrenceChangeAlert: Bool = false
    /// 막은 뒤 반복만 원래대로 돌린 수정 — 안내 「확인」 뒤에 저장 (다른 수정의 「이 항목만/이후 모두」 창과 겹치지 않게)
    private var pendingPastRecurrenceKeptEdit: Todo? = nil
    /// 막은 수정에 반복 주기 말고 다른 수정도 있었는지 (안내 문구용)
    private(set) var pastRecurrenceKeptHasOtherChanges = false
    private(set) var pendingRecurringEdit: RecurringEditPendingInfo? = nil

    var showSendRecurringToInboxAlert: Bool = false
    private(set) var pendingInboxSendTodo: Todo? = nil

    var showsTodoListLoading: Bool {
        filteredTodos.isEmpty && (isLoading || isAwaitingInitialNotionLoad)
    }

    /// 빈 목록 UI 분기. View는 이 값으로만 표시를 가른다.
    var emptyStateKind: TodoEmptyStateKind {
        guard filteredTodos.isEmpty else { return .notEmpty }

        // 완료 숨김·카테고리 필터로만 비는 경우
        if !todosForSelectedDate.isEmpty { return .plain }

        guard PlannerService.shared.selectedPlanner?.isNotionConnected == true else {
            return .plain
        }

        // quiet 포함 진행 중 — 안내 숨김 (로딩 UI는 showsTodoListLoading이 별도 담당)
        if notionSyncTask != nil { return .plain }

        // 명시적 pull 실패만 새로고침 안내
        if lastNotionPullSucceeded == false { return .notionPullHint }

        return .plain
    }

    // MARK: - Computed

    var activeCategories: [Category] { categoryService.activeCategories }

    /// 하루 리포트 카드·노션 「완료율_앱」. 「미룬 할 일 통계에 포함」을 켜면 그날 미룬 일을 못 한 일로 셈
    var completionRate: Double {
        let total = totalCount
        guard total > 0 else { return 0 }
        return Double(completedCount) / Double(total)
    }

    var completedCount: Int { todosForSelectedDate.filter(\.isCompleted).count }
    var totalCount: Int { todosForSelectedDate.count + statsPostponedCount }

    // MARK: - 미룬 일 통계

    /// 고른 날에서 다른 날로 미룬 할 일 수 (스위치와 상관없이 셈. 반영은 켰을 때만)
    private(set) var postponedCountForSelectedDate: Int = 0

    /// 지금 플래너의 「미룬 할 일 통계에 포함」
    var includesPostponedInStats: Bool {
        PostponeStatsSetting.shared.isEnabled(plannerId: PlannerService.shared.selectedPlanner?.id)
    }

    func setIncludesPostponedInStats(_ enabled: Bool) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        guard let plannerId = PlannerService.shared.selectedPlanner?.id else { return }
        PostponeStatsSetting.shared.setEnabled(enabled, plannerId: plannerId)
    }

    private var statsPostponedCount: Int {
        includesPostponedInStats ? postponedCountForSelectedDate : 0
    }

    private func refreshPostponedCount(for date: Date) {
        let hiddenIds = Set(CategoryService.shared.store.filter(\.isHidden).map(\.id))
        let count = PostponeStatsService.shared.count(
            on: date,
            plannerId: PlannerService.shared.selectedPlanner?.id,
            excludingCategoryIds: hiddenIds
        )
        if postponedCountForSelectedDate != count {
            postponedCountForSelectedDate = count
        }
    }

    private var todosForSelectedDate: [Todo] {
        todos.filter {
            guard let date = $0.date else { return false }
            return Calendar.current.isDate(date, inSameDayAs: selectedDate)
        }
    }

    var displayedTodos: [Todo] {
        let dated = todosForSelectedDate
        // 고정 → 일반 → 완료. 고정·일반 안에서는 손으로 정한 순서(없으면 만든 순서)
        let pinned   = dated.filter {  $0.isPinned && !$0.isCompleted }
                            .sorted { $0.listSortKey < $1.listSortKey }
        let normal   = dated.filter { !$0.isPinned && !$0.isCompleted }
                            .sorted { $0.listSortKey < $1.listSortKey }
        let completed: [Todo]
        if hideCompleted {
            if let revealId = navigationRevealTodoId {
                completed = dated.filter { $0.isCompleted && $0.id == revealId }
                    .sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
            } else {
                completed = []
            }
        } else {
            completed = dated.filter { $0.isCompleted }
                .sorted { ($0.completedAt ?? $0.createdAt) > ($1.completedAt ?? $1.createdAt) }
        }
        return pinned + normal + completed
    }

    /// 화면에 쓰는 필터. 구독이 확인된 무료 사용자이고 원본이 2개 이상이면 전체로 보여 준다. 저장값은 바꾸지 않는다.
    var effectiveCategoryFilter: Set<String> {
        let original = selectedCategoryFilter
        guard hasConfirmedSubscriptionForFilter,
              !SubscriptionManager.shared.isPro,
              original.count >= 2 else {
            return original
        }
        return []
    }

    var filteredTodos: [Todo] {
        if let peekId = peekCategoryId {
            return displayedTodos.filter { matchesSingleCategory($0, peekId) || $0.id == navigationRevealTodoId }
        }
        if effectiveCategoryFilter.isEmpty { return displayedTodos }
        return displayedTodos.filter { matchesCategoryFilter($0) || $0.id == navigationRevealTodoId }
    }

    var defaultCategoryIdForNewTodo: String? {
        if let peekId = peekCategoryId, peekId != Self.uncategorizedFilterId {
            return peekId
        }
        guard effectiveCategoryFilter.count == 1,
              let id = effectiveCategoryFilter.first,
              id != Self.uncategorizedFilterId else { return nil }
        return id
    }

    // MARK: - 순서 바꾸기

    /// 목록에서 끌어 옮김 (`filteredTodos` 기준 위치). 고정·일반 묶음 안에서만 움직이고, 완료는 옮기지 않는다.
    /// 묶음 밖으로 끌면 묶음 맨 앞/맨 뒤에 놓인다. 위아래 이웃 키의 가운데 값을 줘서 이 할 일 1개만 저장한다
    func moveTodos(from source: IndexSet, to destination: Int) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        let visible = filteredTodos
        guard source.count == 1, let sourceIndex = source.first, visible.indices.contains(sourceIndex) else { return }
        let moving = visible[sourceIndex]
        guard !moving.isCompleted else { return }

        var reordered = visible
        reordered.remove(at: sourceIndex)
        let insertIndex = min(destination > sourceIndex ? destination - 1 : destination, reordered.count)
        reordered.insert(moving, at: insertIndex)

        func isSameGroup(_ todo: Todo) -> Bool {
            !todo.isCompleted && todo.isPinned == moving.isPinned && todo.id != moving.id
        }
        let previous = reordered[..<insertIndex].last(where: isSameGroup)
        let next = reordered[(insertIndex + 1)...].first(where: isSameGroup)
        let newOrder: Double
        switch (previous, next) {
        case let (prev?, nxt?): newOrder = (prev.listSortKey + nxt.listSortKey) / 2
        case let (prev?, nil): newOrder = prev.listSortKey + 60
        case let (nil, nxt?): newOrder = nxt.listSortKey - 60
        case (nil, nil): return
        }
        guard newOrder != moving.listSortKey else { return }

        guard let index = todos.firstIndex(where: { $0.id == moving.id }) else { return }
        todos[index].manualSortOrder = newOrder
        do {
            try service.setManualSortOrder(id: moving.id, order: newOrder)
        } catch {
            AppLogger.shared.error("TodoViewModel", "순서 저장 실패 \(error.localizedDescription)")
        }
        updateWidget()
    }

    private func matchesCategoryFilter(_ todo: Todo) -> Bool {
        let filter = effectiveCategoryFilter
        if filter.isEmpty { return true }
        if let categoryId = todo.categoryId {
            return filter.contains(categoryId)
        }
        return filter.contains(Self.uncategorizedFilterId)
    }

    private func matchesSingleCategory(_ todo: Todo, _ categoryId: String) -> Bool {
        if let todoCategoryId = todo.categoryId {
            return todoCategoryId == categoryId
        }
        return categoryId == Self.uncategorizedFilterId
    }

    func category(for id: String?) -> Category? {
        guard let id else { return nil }
        return categoryService.activeCategories.first(where: { $0.id == id })
    }

    // MARK: - Data

    func onAppear() async {
        await fetchLocalTodos()
        if todosForSelectedDate.isEmpty {
            await syncFromNotion(immediate: true, initialLoad: true)
        } else {
            scheduleDebouncedNotionSync()
        }
        if isFirstLaunch {
            isFirstLaunch = false
        }
        await confirmSubscriptionForFilter()
    }

    func switchPlanner() async {
        cancelInFlightFetches()
        todos = []
        let plannerId = PlannerService.shared.selectedPlanner?.id
        categoryFilterPlannerId = plannerId
        if keepsCategoryFilter {
            selectedCategoryFilter = Self.storedFilter(for: plannerId)
        }
        await categoryService.refresh()
        await syncFromNotion(immediate: true)
    }

    func handleForegroundRefresh() async {
        guard !isHandlingForegroundRefresh else { return }
        isHandlingForegroundRefresh = true
        defer { isHandlingForegroundRefresh = false }

        let timeout = Date.now.addingTimeInterval(5)
        while SyncQueueManager.shared.hasPendingItems && Date.now < timeout {
            try? await Task.sleep(for: .milliseconds(200))
        }
        let hadLocalData = !todosForSelectedDate.isEmpty
        await syncFromNotion(immediate: true, quiet: hadLocalData)
    }

    func refreshFromNotion() async {
        await syncFromNotion(immediate: true)
    }

    func fetchLocalTodos(for date: Date? = nil) async {
        localFetchTask?.cancel()
        let targetDate = date ?? selectedDate
        let task = Task { @MainActor in
            defer { localFetchTask = nil }
            await performFetchLocalTodos(for: targetDate)
        }
        localFetchTask = task
        await task.value
    }

    func scheduleDebouncedNotionSync(for date: Date? = nil) {
        dateSyncDebounceTask?.cancel()
        let targetDate = date ?? selectedDate
        dateSyncDebounceTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: Self.dateSyncDebounceNanoseconds)
            guard !Task.isCancelled else { return }
            guard Calendar.current.isDate(selectedDate, inSameDayAs: targetDate) else { return }
            // push 큐가 처리 중이면 pull을 미룸 — stale 응답 유발 창을 좁힘
            let timeout = Date.now.addingTimeInterval(5)
            while SyncQueueManager.shared.hasPendingItems && Date.now < timeout {
                try? await Task.sleep(for: .milliseconds(200))
                guard !Task.isCancelled else { return }
                guard Calendar.current.isDate(selectedDate, inSameDayAs: targetDate) else { return }
            }
            let hadLocalData = !todosForSelectedDate.isEmpty
            await syncFromNotion(for: targetDate, immediate: true, quiet: hadLocalData)
        }
    }

    func syncFromNotion(
        for date: Date? = nil,
        immediate: Bool = false,
        quiet: Bool = false,
        initialLoad: Bool = false
    ) async {
        if !immediate {
            scheduleDebouncedNotionSync(for: date)
            return
        }

        dateSyncDebounceTask?.cancel()
        dateSyncDebounceTask = nil

        let targetDate = date ?? selectedDate
        await fetchLocalTodos(for: targetDate)

        guard PlannerService.shared.selectedPlanner?.isNotionConnected == true else { return }

        notionSyncTask?.cancel()
        notionSyncTask = nil

        let task = Task { @MainActor in
            defer {
                isNotionSyncing = false
                isAwaitingInitialNotionLoad = false
                notionSyncTask = nil
            }
            if initialLoad {
                isAwaitingInitialNotionLoad = true
            } else if !quiet {
                isNotionSyncing = true
            }
            await syncNotionCategoriesIfNeeded()
            if let succeeded = await service.syncTodosFromNotion(for: targetDate) {
                recordNotionPull(succeeded: succeeded)
            }
            guard !Task.isCancelled else { return }
            guard Calendar.current.isDate(selectedDate, inSameDayAs: targetDate) else { return }
            await loadTodosFromStore(for: targetDate, animated: quiet || initialLoad)
        }
        notionSyncTask = task
        await task.value
    }

    @MainActor
    private func recordNotionPull(succeeded: Bool) {
        lastNotionPullSucceeded = succeeded
    }

    @MainActor
    private func performFetchLocalTodos(for date: Date) async {
        let shouldShowLoading = todosForSelectedDate.isEmpty
            && Calendar.current.isDate(date, inSameDayAs: selectedDate)
        if shouldShowLoading { isLoading = true }
        defer { isLoading = false }

        guard !Task.isCancelled else { return }
        guard Calendar.current.isDate(selectedDate, inSameDayAs: date) else { return }
        await loadTodosFromStore(for: date, animated: false)
    }

    /// 저장소 → `todos` 반영의 단일 진입점. `fetchTodos` 결과를 직접 대입하지 않는다.
    @MainActor
    private func loadTodosFromStore(for date: Date, animated: Bool) async {
        let fetched = RecurringTodoManager.shared.attachingSeries(
            to: await service.fetchTodos(for: date)
        )
        guard !Task.isCancelled else { return }
        guard Calendar.current.isDate(selectedDate, inSameDayAs: date) else { return }
        refreshPostponedCount(for: date)
        applyTodosUpdate(fetched, animated: animated)
        recurringPreviews = RecurringTodoManager.shared.previewOccurrences(
            on: date,
            existingTitles: Set(fetched.map(\.title))
        )
        loadedDay = Calendar.current.startOfDay(for: date)
    }

    /// 카테고리 필터·peek을 미리보기에도 똑같이 적용
    var visibleRecurringPreviews: [RecurringOccurrencePreview] {
        recurringPreviews.filter { preview in
            let key = preview.categoryId ?? Self.uncategorizedFilterId
            if let peekId = peekCategoryId { return key == peekId }
            let filter = effectiveCategoryFilter
            return filter.isEmpty || filter.contains(key)
        }
    }

    func tapRecurringPreview() {
        showRecurringPreviewInfo = true
    }

    func confirmRecurringPreviewInfo() {
        showRecurringPreviewInfo = false
    }

    func cancelRecurringPreviewInfo() {
        showRecurringPreviewInfo = false
    }

    @MainActor
    private func applyTodosUpdate(_ incoming: [Todo], animated: Bool) {
        let filtered = excludingHiddenCategoryTodos(incoming)

        guard TodoListDiff.hasChanges(current: todos, incoming: filtered) else {
            validateCategoryFilter()
            return
        }

        let merged = TodoListDiff.merged(current: todos, incoming: filtered)
        let apply = {
            self.todos = merged
            self.validateCategoryFilter()
            self.updateWidget()
        }

        if animated {
            withAnimation(.easeInOut(duration: 0.3)) { apply() }
        } else {
            apply()
        }
    }

    /// 숨긴 카테고리 할일 제외 — 목록 반영 시 유일한 필터.
    private func excludingHiddenCategoryTodos(_ todos: [Todo]) -> [Todo] {
        let hiddenCategoryIds = Set(
            CategoryService.shared.store
                .filter(\.isHidden)
                .map(\.id)
        )
        return todos.filter { todo in
            guard let categoryId = todo.categoryId else { return true }
            return !hiddenCategoryIds.contains(categoryId)
        }
    }

    private func syncNotionCategoriesIfNeeded() async {
        guard let plannerId = PlannerService.shared.selectedPlanner?.id else { return }
        await CategoryNotionSync.shared.syncCategoriesByName(plannerId: plannerId)
    }

    private func updateWidget() {
        guard Calendar.current.isDateInToday(selectedDate) else { return }
        WidgetDataProvider.shared.update(
            allTodos: todos,
            listTodos: displayedTodos,
            plannerName: plannerName
        )
    }

    private func validateCategoryFilter() {
        let plannerId = PlannerService.shared.selectedPlanner?.id
        guard plannerId == categoryFilterPlannerId else { return }

        var allowed = Set(categoryService.activeCategories.map(\.id))
        allowed.insert(Self.uncategorizedFilterId)

        if !selectedCategoryFilter.isEmpty {
            let pruned = selectedCategoryFilter.intersection(allowed)
            if pruned != selectedCategoryFilter {
                selectedCategoryFilter = pruned
            }
        }
        persistCurrentPlannerFilter()

        // 칩 바가 없으면 peek를 종료할 수단이 없으므로 해제한다.
        if categoryService.activeCategories.isEmpty {
            peekCategoryId = nil
            return
        }

        if let peekId = peekCategoryId, !allowed.contains(peekId) {
            peekCategoryId = nil
        }
    }

    // MARK: - Actions

    func peekCategory(_ categoryId: String) {
        peekCategoryId = categoryId
    }

    func clearCategoryPeek() {
        peekCategoryId = nil
    }

    func clearCategoryFilter() {
        selectedCategoryFilter = []
        persistCurrentPlannerFilter()
    }

    func setKeepsCategoryFilter(_ isOn: Bool) {
        keepsCategoryFilter = isOn
        UserDefaults.standard.set(isOn, forKey: Self.keepCategoryFilterKey)
        if isOn {
            persistCurrentPlannerFilter()
        } else {
            UserDefaults.standard.removeObject(forKey: Self.categoryFilterByPlannerKey)
        }
    }

    func toggleCategoryFilter(_ categoryId: String) {
        let base = effectiveCategoryFilter
        if base.contains(categoryId) {
            var next = base
            next.remove(categoryId)
            selectedCategoryFilter = next
            persistCurrentPlannerFilter()
            return
        }

        if base.count >= 1 && !SubscriptionManager.shared.isPro {
            showCategoryFilterPaywall = true
            return
        }

        var next = base
        next.insert(categoryId)
        selectedCategoryFilter = next
        persistCurrentPlannerFilter()
    }

    /// 플래너 삭제 시 그 플래너 키만 제거. 토글과 다른 플래너 값은 그대로 둔다.
    static func removePersistedCategoryFilter(plannerId: String) {
        var map = filterMap()
        guard map.removeValue(forKey: plannerId) != nil else { return }
        if map.isEmpty {
            UserDefaults.standard.removeObject(forKey: categoryFilterByPlannerKey)
        } else {
            saveFilterMap(map)
        }
    }

    /// `updatePurchasedProducts()`가 끝난 뒤에만 무료 다중 필터를 전체로 보여 준다. 저장값은 건드리지 않는다.
    @MainActor
    private func confirmSubscriptionForFilter() async {
        guard !hasConfirmedSubscriptionForFilter else { return }
        await SubscriptionManager.shared.updatePurchasedProducts()
        hasConfirmedSubscriptionForFilter = true
    }

    private func persistCurrentPlannerFilter() {
        guard keepsCategoryFilter else { return }
        guard let plannerId = categoryFilterPlannerId, plannerId == PlannerService.shared.selectedPlanner?.id, !plannerId.isEmpty else { return }
        var map = Self.filterMap()
        if let existing = map[plannerId], Set(existing) == selectedCategoryFilter { return }
        map[plannerId] = Array(selectedCategoryFilter)
        Self.saveFilterMap(map)
    }

    private static func storedFilter(for plannerId: String?) -> Set<String> {
        guard let plannerId, !plannerId.isEmpty else { return [] }
        return Set(filterMap()[plannerId] ?? [])
    }

    private static func filterMap() -> [String: [String]] {
        guard let data = UserDefaults.standard.data(forKey: categoryFilterByPlannerKey) else { return [:] }
        return (try? JSONDecoder().decode([String: [String]].self, from: data)) ?? [:]
    }

    private static func saveFilterMap(_ map: [String: [String]]) {
        guard let data = try? JSONEncoder().encode(map) else { return }
        UserDefaults.standard.set(data, forKey: categoryFilterByPlannerKey)
    }

    func dismissCategoryFilterPaywall() {
        showCategoryFilterPaywall = false
    }

    func toggleTodo(_ todo: Todo) {
        guard let index = todos.firstIndex(where: { $0.id == todo.id }) else { return }
        todos[index].isCompleted.toggle()
        todos[index].completedAt = todos[index].isCompleted ? .now : nil
        todos[index].markLocallyModified()
        let updated = todos[index]
        notionSyncTask?.cancel()
        notionSyncTask = nil
        Task { try? await service.updateTodo(updated) }
        updateWidget()
    }

    func pinTodo(_ todo: Todo) {
        notionSyncTask?.cancel()
        notionSyncTask = Task { @MainActor in
            try? await Task.sleep(nanoseconds: 200_000_000)
            guard let index = todos.firstIndex(where: { $0.id == todo.id }) else { return }
            withAnimation(.easeInOut(duration: 0.3)) {
                todos[index].isPinned.toggle()
            }
            todos[index].markLocallyModified()
            let updated = todos[index]
            try? await service.updateTodo(updated)
            updateWidget()
        }
    }

    func addTodo(title: String, memo: String? = nil, categoryId: String? = nil, date: Date? = nil, scheduledTime: Date? = nil, alarmOffset: Int? = nil, recurrenceRule: RecurrenceRule? = nil, recurrenceEndDate: Date? = nil, recurrenceCount: Int? = nil) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        if let recurrenceRule {
            Task {
                do {
                    _ = try await RecurringTodoManager.shared.createSeries(
                        title: trimmed,
                        memo: memo,
                        categoryId: categoryId,
                        plannerId: PlannerService.shared.selectedPlanner?.id,
                        originDate: date ?? selectedDate,
                        scheduledTime: scheduledTime,
                        alarmOffset: alarmOffset,
                        rule: recurrenceRule,
                        endDate: recurrenceEndDate,
                        occurrenceLimit: recurrenceCount
                    )
                    await replaceTodosFromStore()
                    updateWidget()
                } catch {
                    showTodoSaveFailedAlert = true
                }
            }
            return
        }
        let todo = Todo(
            title: trimmed, memo: memo,
            date: date ?? selectedDate,
            categoryId: categoryId,
            plannerId: PlannerService.shared.selectedPlanner?.id,
            scheduledTime: scheduledTime, alarmOffset: alarmOffset,
            localModifiedAt: .now
        )
        todos.append(todo)
        updateWidget()
        Task { try? await service.saveTodo(todo) }
    }

    /// 날짜 없는 인박스 항목 생성. 오늘 목록에는 넣지 않음.
    func addInboxTodo(title: String, memo: String? = nil, categoryId: String? = nil) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        let trimmed = title.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        Task { try? await service.saveInboxTodo(title: trimmed, memo: memo, categoryId: categoryId) }
    }

    /// 할 일 1개 삭제. 흔들어서 되돌리기는 항상 등록하고, 확인 없이 지운 경우만 배너도 띄운다
    func deleteTodo(_ todo: Todo, showsUndoBanner: Bool = false) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        let snapshot = service.todoSnapshot(id: todo.id) ?? todo
        todos.removeAll { $0.id == todo.id }
        updateWidget()
        Task { try? await service.deleteTodo(id: todo.id) }
        registerUndoForDelete(snapshot, showsBanner: showsUndoBanner)
    }

    /// 스와이프·길게 누른 메뉴의 삭제. 일반 할 일은 확인 없이 바로 지우고 「실행 취소」 배너,
    /// 반복 할 일은 「이 항목만 / 이후 모두」를 골라야 해서 창을 띄운다
    func requestDelete(_ todo: Todo) {
        if todo.recurrenceId != nil {
            pendingDeleteTodo = todo
            showDeleteAlert = true
        } else {
            deleteTodo(todo, showsUndoBanner: true)
        }
    }

    /// 반복 할 일 「이 항목만 삭제」 — 고르는 창(확인 아님) 뒤라 배너도 띄운다 (「이후 모두」와 같게)
    func confirmDeleteSingle() {
        guard let todo = pendingDeleteTodo else { return }
        pendingDeleteTodo = nil
        deleteTodo(todo, showsUndoBanner: true)
    }

    func confirmDeleteFuture() {
        guard let todo = pendingDeleteTodo else { return }
        guard let rid = todo.recurrenceId else { pendingDeleteTodo = nil; return }
        pendingDeleteTodo = nil
        todos.removeAll {
            guard $0.recurrenceId == rid, let left = $0.date, let right = todo.date else { return false }
            return left >= right
        }
        guard let fromDate = todo.date else { return }
        if let snapshot = RecurringTodoManager.shared.capSnapshot(seriesId: rid, from: fromDate) {
            AppUndoCenter.shared.register(
                confirmTitle: String(localized: "'\(todo.title)' 이후 반복 삭제를 되돌릴까요?"),
                bannerMessage: String(localized: "할 일을 삭제했어요."),
                bannerScope: .todo
            ) { [weak self] in
                await RecurringTodoManager.shared.restoreCap(snapshot)
                await self?.reloadAfterUndo()
            }
        }
        Task {
            await RecurringTodoManager.shared.capSeriesEndDate(seriesId: rid, beforeDate: fromDate)
        }
    }

    func cancelDelete() {
        pendingDeleteTodo = nil
    }

    // MARK: - Edit Sheet Delete Alert

    var showEditDeleteAlert: Bool = false
    private(set) var pendingEditDeleteTodo: Todo? = nil

    func requestEditDelete(_ todo: Todo) {
        pendingEditDeleteTodo = todo
        showEditDeleteAlert = true
    }

    func cancelEditDelete() {
        pendingEditDeleteTodo = nil
    }

    func confirmEditDelete() {
        guard let todo = pendingEditDeleteTodo else { return }
        pendingEditDeleteTodo = nil
        // 편집 화면은 이미 확인 창을 거쳤으므로 배너 없이 지운다 (반복 할 일은 범위 고르기 창)
        if todo.recurrenceId != nil {
            requestDelete(todo)
        } else {
            deleteTodo(todo)
        }
    }

    // MARK: - Recurring Edit Alert

    var recurringEditAlertTitle: String {
        pendingRecurringEdit?.changeType.alertTitle ?? String(localized: "반복 투두 편집")
    }

    var recurringEditAlertMessage: String {
        pendingRecurringEdit?.changeType.alertMessage ?? String(localized: "어떻게 변경할까요?")
    }

    var recurringEditSingleLabel: String {
        pendingRecurringEdit?.changeType.singleLabel ?? String(localized: "이 항목만 변경")
    }

    var recurringEditFutureLabel: String {
        pendingRecurringEdit?.changeType.futureLabel ?? String(localized: "이후 항목 모두 변경")
    }

    func cancelRecurringEdit() {
        pendingRecurringEdit = nil
    }

    func confirmRecurringEditSingle() {
        guard let info = pendingRecurringEdit else { return }
        pendingRecurringEdit = nil
        Task {
            try? await RecurringTodoEditHandler.applySingleOnly(
                original: info.original, updated: info.updated, changeType: info.changeType
            )
            await replaceTodosFromStore()
        }
    }

    func confirmRecurringEditFuture() {
        guard let info = pendingRecurringEdit else { return }
        pendingRecurringEdit = nil
        Task {
            try? await RecurringTodoEditHandler.applyFromNowOn(
                original: info.original, updated: info.updated, changeType: info.changeType
            )
            await replaceTodosFromStore()
        }
    }

    private func cancelInFlightFetches() {
        localFetchTask?.cancel()
        localFetchTask = nil
        dateSyncDebounceTask?.cancel()
        dateSyncDebounceTask = nil
        notionSyncTask?.cancel()
        notionSyncTask = nil
    }

    @MainActor
    private func replaceTodosFromStore() async {
        await loadTodosFromStore(for: selectedDate, animated: false)
    }

    func moveToTomorrow(_ todo: Todo) {
        guard let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) else { return }
        confirmMoveIfMeasured(todo, to: nextDay) { [weak self] in
            self?.applyMoveToTomorrow(todo, nextDay: nextDay)
        }
    }

    private func applyMoveToTomorrow(_ todo: Todo, nextDay: Date) {
        var moved = todo
        TodoScheduledTime.applyingDateChange(to: &moved, newDate: nextDay)
        todos.removeAll { $0.id == todo.id }
        cancelInFlightFetches()
        Task {
            try? await service.updateTodo(moved)
            await replaceTodosFromStore()
        }
        registerUndoForUpdate(original: todo, confirmTitle: String(localized: "'\(todo.title)' 날짜를 원래대로 되돌릴까요?"))
    }

    func changeTodoDate(_ todo: Todo, to newDate: Date) {
        confirmMoveIfMeasured(todo, to: newDate) { [weak self] in
            self?.applyChangeTodoDate(todo, to: newDate)
        }
    }

    private func applyChangeTodoDate(_ todo: Todo, to newDate: Date) {
        var updated = todo
        TodoScheduledTime.applyingDateChange(to: &updated, newDate: newDate)
        updated.markLocallyModified()
        if let updatedDate = updated.date,
           Calendar.current.isDate(updatedDate, inSameDayAs: selectedDate) {
            if let index = todos.firstIndex(where: { $0.id == todo.id }) {
                todos[index] = updated
            }
        } else {
            todos.removeAll { $0.id == todo.id }
        }
        cancelInFlightFetches()
        Task {
            try? await service.updateTodo(updated)
            await replaceTodosFromStore()
        }
    }

    func sendToInbox(_ todo: Todo) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        confirmMoveIfMeasured(todo, to: nil) { [weak self] in
            self?.proceedSendToInbox(todo)
        }
    }

    private func proceedSendToInbox(_ todo: Todo) {
        if todo.recurrenceId != nil {
            pendingInboxSendTodo = todo
            showSendRecurringToInboxAlert = true
            return
        }
        applySendToInbox(todo, detachingFromSeries: false)
    }

    func cancelSendRecurringToInbox() {
        pendingInboxSendTodo = nil
    }

    func confirmSendRecurringToInboxSingle() {
        guard let todo = pendingInboxSendTodo else { return }
        pendingInboxSendTodo = nil
        applySendToInbox(todo, detachingFromSeries: true)
    }

    func confirmSendRecurringToInboxFuture() {
        guard let todo = pendingInboxSendTodo else { return }
        pendingInboxSendTodo = nil
        Task { @MainActor in
            if let seriesId = todo.recurrenceId, let fromDate = todo.date {
                await RecurringTodoManager.shared.capSeriesEndDate(
                    seriesId: seriesId, beforeDate: fromDate, excludingId: todo.id
                )
            }
            applySendToInbox(todo, detachingFromSeries: true)
        }
    }

    private func applySendToInbox(_ todo: Todo, detachingFromSeries: Bool) {
        var updated = todo
        if detachingFromSeries {
            updated.recurrenceId = nil
            updated.recurrenceRule = nil
            updated.recurrenceEndDate = nil
            updated.recurrenceCount = nil
        }
        let hadAlarm = updated.alarmOffset != nil
        updated.date = nil
        updated.scheduledTime = nil
        updated.alarmOffset = nil
        updated.snoozedUntil = Date.now.addingTimeInterval(-1)
        updated.markLocallyModified()
        todos.removeAll { $0.id == todo.id }
        if hadAlarm {
            TodoNotificationManager.shared.cancel(for: todo.id)
        }
        cancelInFlightFetches()
        Task {
            try? await service.updateTodo(updated)
            await replaceTodosFromStore()
        }
        // 반복에서 떼어 낸 경우는 반복 규칙까지 바뀌어서 되돌리지 않는다
        if !detachingFromSeries {
            registerUndoForUpdate(original: todo, confirmTitle: String(localized: "'\(todo.title)' 날짜를 원래대로 되돌릴까요?"))
        }
    }

    // MARK: - 측정한 할 일 미루기 확인

    var showMeasuredMoveAlert: Bool = false
    /// 확인 창에 보여 줄 잰 시간 (예: 「1시간 30분」)
    private(set) var measuredMoveDurationText: String = ""
    @ObservationIgnored private var pendingMeasuredMove: (() -> Void)?

    /// 할 일이 원래 날에서 다른 날·수집함으로 갈 때, 그날 타임블록 측정 기록이 있으면 먼저 묻는다.
    /// 옮기면 그날 블록과 측정 기록이 지워지기 때문 (`TimeBlockService.reconcileMovedBlocks`). 기록이 없으면 바로 진행
    private func confirmMoveIfMeasured(_ todo: Todo, to newDate: Date?, proceed: @escaping () -> Void) {
        guard let oldDate = todo.date else { proceed(); return }
        if let newDate, Calendar.current.isDate(newDate, inSameDayAs: oldDate) { proceed(); return }
        let seconds = FocusSessionService.shared.measuredSeconds(todoId: todo.id, day: oldDate)
        guard seconds > 0 else { proceed(); return }
        let minutes = max(Int((seconds / 60).rounded()), 1)
        measuredMoveDurationText = Duration.seconds(minutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .wide))
        pendingMeasuredMove = proceed
        showMeasuredMoveAlert = true
    }

    func cancelMeasuredMove() {
        pendingMeasuredMove = nil
    }

    func confirmMeasuredMove() {
        guard let proceed = pendingMeasuredMove else { return }
        pendingMeasuredMove = nil
        // 반복 할 일이면 이어서 다른 확인 창이 뜰 수 있어 이 창이 닫힌 뒤 진행
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(300))
            proceed()
        }
    }

    // MARK: - 실행 취소

    private func registerUndoForDelete(_ snapshot: Todo, showsBanner: Bool) {
        AppUndoCenter.shared.register(
            confirmTitle: String(localized: "'\(snapshot.title)' 삭제를 되돌릴까요?"),
            bannerMessage: showsBanner ? String(localized: "할 일을 삭제했어요.") : nil,
            bannerScope: .todo
        ) { [weak self] in
            try? await TodoService.shared.restoreDeletedTodo(snapshot)
            await self?.reloadAfterUndo()
        }
    }

    /// 날짜·상태를 바꾼 작업 → 바꾸기 전 모습으로 저장 (노션·알림은 `updateTodo` 평소 경로)
    private func registerUndoForUpdate(original: Todo, confirmTitle: String) {
        AppUndoCenter.shared.register(confirmTitle: confirmTitle) { [weak self] in
            var restored = original
            restored.markLocallyModified()
            try? await TodoService.shared.updateTodo(restored)
            await self?.reloadAfterUndo()
        }
    }

    @MainActor
    private func reloadAfterUndo() async {
        cancelInFlightFetches()
        await replaceTodosFromStore()
        updateWidget()
    }

    func saveTodoEdit(_ updated: Todo) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        let before = todos.first(where: { $0.id == updated.id }) ?? updated
        confirmMoveIfMeasured(before, to: updated.date) { [weak self] in
            self?.proceedSaveTodoEdit(updated)
        }
    }

    private func proceedSaveTodoEdit(_ updated: Todo) {
        let original: Todo
        if let listed = todos.first(where: { $0.id == updated.id }) {
            original = RecurringTodoManager.shared.attachingSeries(to: listed)
        } else {
            original = RecurringTodoManager.shared.attachingSeries(to: updated)
        }

        if original.recurrenceId == nil, updated.recurrenceRule != nil {
            Task {
                var adopted = updated
                adopted.recurrenceId = adopted.recurrenceId ?? UUID().uuidString
                do {
                    try RecurringTodoManager.shared.adoptExistingTodoAsSeriesOrigin(adopted)
                    try await service.updateTodo(adopted)
                    await RecurringTodoManager.shared.materializeDue()
                    await replaceTodosFromStore()
                } catch {
                    await replaceTodosFromStore()
                    showTodoSaveFailedAlert = true
                }
            }
            return
        }

        if let changeType = RecurringTodoEditHandler.detectChange(original: original, updated: updated) {
            // 지난 할 일에서 주기 변경·반복 해제를 하면 그 뒤 할 일을 지우고 다시 만들면서
            // 체크 기록이 사라지거나 노션과 어긋났음 → 반복은 그대로 두고, 다른 수정만 저장한 뒤 안내
            if (changeType == .changeRule || changeType == .removeRecurrence), Self.isPastDay(original.date) {
                var kept = updated
                kept.recurrenceId = original.recurrenceId
                kept.recurrenceRule = original.recurrenceRule
                kept.recurrenceEndDate = original.recurrenceEndDate
                kept.recurrenceCount = original.recurrenceCount
                pendingPastRecurrenceKeptEdit = kept
                pastRecurrenceKeptHasOtherChanges =
                    RecurringTodoEditHandler.detectChange(original: original, updated: kept) != nil
                    || original.date != kept.date
                showPastRecurrenceChangeAlert = true
                return
            }
            if changeType == .changeEndCondition {
                // 종료 조건 변경은 alert 없이 시리즈 전체에 적용
                Task {
                    try? await RecurringTodoEditHandler.applyFromNowOn(
                        original: original, updated: updated, changeType: changeType
                    )
                    await replaceTodosFromStore()
                }
            } else {
                pendingRecurringEdit = RecurringEditPendingInfo(
                    original: original, updated: updated, changeType: changeType
                )
                showRecurringEditAlert = true
            }
            return
        }
        performSaveTodoEdit(updated)
    }

    /// 인라인 제목 수정 — 기존 `saveTodoEdit` Offline-First 경로 재사용.
    func updateTodoTitle(_ todo: Todo, title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        guard trimmed != todo.title else { return }
        var updated = todo
        updated.title = trimmed
        saveTodoEdit(updated)
    }

    private static func isPastDay(_ date: Date?) -> Bool {
        guard let date else { return false }
        let calendar = Calendar.current
        return calendar.startOfDay(for: date) < calendar.startOfDay(for: .now)
    }

    var pastRecurrenceChangeAlertMessage: String {
        pastRecurrenceKeptHasOtherChanges
            ? String(localized: "반복 주기는 그대로 두고, 다른 수정만 저장할게요.")
            : String(localized: "오늘 이후 할 일에서 바꿔 주세요.")
    }

    func cancelPastRecurrenceChangeAlert() {
        showPastRecurrenceChangeAlert = false
    }

    func confirmPastRecurrenceChangeAlert() {
        showPastRecurrenceChangeAlert = false
        guard let kept = pendingPastRecurrenceKeptEdit else { return }
        pendingPastRecurrenceKeptEdit = nil
        // 안내 창이 닫힌 뒤 다음 창(다른 수정의 적용 범위)이 뜰 수 있게 한 박자 뒤에
        Task { @MainActor [weak self] in
            self?.proceedSaveTodoEdit(kept)
        }
    }

    func cancelReadOnlyAlert() {
        showReadOnlyAlert = false
    }

    var showTodoSaveFailedAlert: Bool = false

    func cancelTodoSaveFailedAlert() {
        showTodoSaveFailedAlert = false
    }

    private func performSaveTodoEdit(_ updated: Todo) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        var touched = updated
        if let date = touched.date {
            TodoScheduledTime.applyingDateChange(to: &touched, newDate: date)
        }
        touched.markLocallyModified()
        let isSameDay = touched.date.map { Calendar.current.isDate($0, inSameDayAs: selectedDate) } ?? false
        if isSameDay {
            if let index = todos.firstIndex(where: { $0.id == touched.id }) {
                todos[index] = touched
            }
        } else {
            todos.removeAll { $0.id == touched.id }
        }
        // 사용자가 시간을 명시적으로 제거한 경우 알림 직접 취소
        if touched.scheduledTime == nil {
            TodoNotificationManager.shared.cancel(for: touched.id)
        }
        cancelInFlightFetches()
        // 낙관적 UI → SwiftData 쓰기 → 스토어 재조회 (CacheManager 경로 없음)
        Task {
            do {
                try await service.updateTodo(touched)
                await replaceTodosFromStore()
            } catch {
                await replaceTodosFromStore()
                showTodoSaveFailedAlert = true
            }
        }
    }

    func selectPlanner(_ planner: Planner) {
        PlannerService.shared.selectPlanner(planner)
    }

    func requestDatePicker() {
        showDatePicker = true
    }

    var canGoNextDay: Bool {
        !Calendar.current.isDateInToday(selectedDate)
    }

    func requestPreviousDay() {
        goToPreviousDay()
    }

    func goToPreviousDay() {
        guard let prev = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) else { return }
        selectedDate = prev
    }

    func requestNextDay() {
        let cal = Calendar.current
        guard let next = cal.date(byAdding: .day, value: 1, to: selectedDate) else { return }
        selectedDate = next
    }

    func goToNextDay() {
        guard canGoNextDay else { return }
        guard let next = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) else { return }
        selectedDate = next
    }

    func goToToday() {
        selectedDate = .now
    }

    func navigateToDate(_ date: Date) {
        let cal = Calendar.current
        let target = cal.startOfDay(for: date)
        selectedDate = target
    }

    func prepareRevealForNavigation(todoId: String) {
        navigationRevealTodoId = todoId
    }

    func clearNavigationReveal() {
        navigationRevealTodoId = nil
    }
}
