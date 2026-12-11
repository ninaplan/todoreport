import Foundation
import SwiftData

/// 타임라인 데이터 창구.
/// - 블록: SwiftData 로컬 전용(`TimeBlockItem`). 노션에 올리지 않는다.
/// - 할 일 읽기·완료·생성: 기존 `TodoService` 공개 API만 쓴다 → 노션 동기화·알림·위젯 경로가 투두 탭과 같다.
final class TimeBlockService {
    static let shared = TimeBlockService()
    private init() {}

    var context: ModelContext { PersistenceController.shared.context }

    var currentPlannerId: String? { PlannerService.shared.selectedPlanner?.id }

    // MARK: - 조회

    /// 그날 타임라인에 그릴 블록. 할 일이 다른 날로 옮겨졌으면 숨기고, 삭제됐으면 블록도 지운다.
    func fetchEntries(for day: Date) async -> [TimeBlockEntry] {
        let dayStart = Calendar.current.startOfDay(for: day)
        let blocks = fetchBlocks(day: dayStart)
        guard !blocks.isEmpty else { return [] }

        // 묶음 블록은 할 일 하나에 매이지 않아 아래 정리 규칙 대신 `bundleEntries`가 따로 정리한다
        let bundleBlocks = blocks.filter(\.isBundle)
        let todoBlocks = blocks.filter { !$0.isBundle }

        let todos = await TodoService.shared.fetchTodos(for: dayStart)
        let todoById = Dictionary(todos.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        removeBlocksOfDeletedTodos(todoBlocks.filter { todoById[$0.todoId] == nil })
        // 노션 등에서 다른 날로 옮겨진 할 일의 블록도 숨김 → 5분 뒤 삭제 흐름에 태운다
        let movedTodoIds = todoBlocks.filter { todoById[$0.todoId] == nil }.map(\.todoId)
        if !movedTodoIds.isEmpty {
            reconcileMovedBlocks(todoIds: movedTodoIds)
        }
        let reconciled = clearStaleBlockCompletion(todoBlocks, todoById: todoById)

        // 할 일은 다른 날·수집함으로 갔지만 완료한 블록은 그날 기록으로 남아 있다 → 그날 화면에도 보인다.
        // (`clearStaleBlockCompletion`에는 넣지 않는다 — 넣으면 할 일이 미완료라 블록 체크가 풀림)
        var entryTodoById = todoById
        for block in reconciled where entryTodoById[block.todoId] == nil && Self.isKeptRecord(block) {
            if let todo = fetchTodo(id: block.todoId) {
                entryTodoById[block.todoId] = todo
            }
        }

        let categories = categoryInfoById()
        let bundledEntries = bundleEntries(bundleBlocks, categories: categories)
        let todoEntries: [TimeBlockEntry] = reconciled.compactMap { block in
            guard let todo = entryTodoById[block.todoId] else { return nil }
            let category = todo.categoryId.flatMap { categories[$0] }
            return TimeBlockEntry(
                block: block,
                title: todo.title,
                // 할 일이 완료면 모든 블록 완료, 아니면 블록마다 체크한 것만
                isCompleted: todo.isCompleted || block.isCompleted,
                categoryColorHex: category?.colorHex,
                categoryIcon: category?.icon,
                categoryId: todo.categoryId,
                memo: todo.memo,
                recurrenceId: todo.recurrenceId
            )
        }
        return (todoEntries + bundledEntries).sorted { $0.block.startMinute < $1.block.startMinute }
    }

    /// 블록 고르기 창 목록. 이미 넣은 할 일도 포함한다 (여러 블록에 넣을 수 있음).
    func fetchTodoOptions(for day: Date) async -> [TimeBlockTodoOption] {
        let dayStart = Calendar.current.startOfDay(for: day)
        let todos = await TodoService.shared.fetchTodos(for: dayStart)
        var startsByTodo: [String: [Int]] = [:]
        var minutesByTodo: [String: Int] = [:]
        for block in fetchBlocks(day: dayStart) {
            for todoId in todoIds(placedIn: block) {
                startsByTodo[todoId, default: []].append(block.startMinute)
                minutesByTodo[todoId, default: 0] += block.durationMinutes
            }
        }
        return todos.map { todo in
            TimeBlockTodoOption(
                id: todo.id,
                title: todo.title,
                isCompleted: todo.isCompleted,
                placedStartMinutes: (startsByTodo[todo.id] ?? []).sorted(),
                placedTotalMinutes: minutesByTodo[todo.id] ?? 0
            )
        }
    }

    /// 제안 블록 후보: 시간이 있는 반복 할 일 중 아직 완료 안 했고 그날 블록에 안 넣은 것.
    /// 미래 날짜는 투두 탭과 같은 「예정」 목록(`previewOccurrences`)을 써서 두 탭이 같게 보인다.
    /// 길이·겹침·일과 시간은 화면(ViewModel)에서 블록 단위로 정한다.
    func fetchSuggestions(for day: Date) async -> [TimeBlockSuggestion] {
        let dayStart = Calendar.current.startOfDay(for: day)
        let todos = await TodoService.shared.fetchTodos(for: dayStart)
        let placedTodoIds = Set(fetchBlocks(day: dayStart).flatMap { todoIds(placedIn: $0) })

        var result: [TimeBlockSuggestion] = todos.compactMap { todo in
            guard todo.recurrenceId != nil, !todo.isCompleted,
                  !placedTodoIds.contains(todo.id),
                  let time = todo.scheduledTime else { return nil }
            return TimeBlockSuggestion(
                id: todo.id,
                todoId: todo.id,
                title: todo.title,
                startMinute: TimeBlockLayout.minuteOfDay(time)
            )
        }
        let previews = RecurringTodoManager.shared.previewOccurrences(
            on: dayStart,
            existingTitles: Set(todos.map(\.title))
        )
        result += previews.compactMap { preview in
            guard let time = preview.scheduledTime else { return nil }
            return TimeBlockSuggestion(
                id: preview.id,
                todoId: nil,
                title: preview.title,
                startMinute: TimeBlockLayout.minuteOfDay(time)
            )
        }
        return result.sorted { ($0.startMinute, $0.title) < ($1.startMinute, $1.title) }
    }

    // MARK: - 블록 쓰기

    func createBlock(todoId: String, day: Date, startMinute: Int, endMinute: Int) throws {
        let dayStart = Calendar.current.startOfDay(for: day)
        try validate(day: dayStart, startMinute: startMinute, endMinute: endMinute, excludingId: nil)
        // 블록 체크는 처음에 시작·종료 모두 켬. 실제로 울릴지는 메뉴 「블록 알림」 전체 스위치가 정한다
        // (블록 체크는 「이 블록만 빼기」용 — 메뉴를 끈 동안 만든 블록이 나중에 안 울리는 일이 없게)
        let alarms = TimeBlockNotificationManager.shared
        let item = TimeBlockItem(
            plannerId: currentPlannerId,
            todoId: todoId,
            day: dayStart,
            startMinute: startMinute,
            endMinute: endMinute,
            alarmEnabled: true,
            endAlarmEnabled: true
        )
        context.insert(item)
        try saveContext()
        if alarms.isGloballyEnabled || alarms.isEndGloballyEnabled {
            // 이미 허용·거부한 경우엔 다시 묻지 않는다 (시스템 동작)
            TodoNotificationManager.shared.requestPermission()
        }
        syncAlarm(for: item)
    }

    func updateBlockTime(id: String, startMinute: Int, endMinute: Int) throws {
        guard let item = fetchItem(id: id) else { return }
        try validate(day: item.day, startMinute: startMinute, endMinute: endMinute, excludingId: id)
        item.startMinute = startMinute
        item.endMinute = endMinute
        try saveContext()
        syncAlarm(for: item)
    }

    func setAlarms(id: String, startEnabled: Bool, endEnabled: Bool) throws {
        guard let item = fetchItem(id: id) else { return }
        guard item.alarmEnabled != startEnabled || item.endAlarmEnabled != endEnabled else { return }
        item.alarmEnabled = startEnabled
        item.endAlarmEnabled = endEnabled
        try saveContext()
        syncAlarm(for: item)
    }

    /// 할 일까지 삭제. 할 일 삭제는 투두 탭과 같은 경로(`TodoService.deleteTodo` → 노션 삭제 큐·알림 취소),
    /// 「이후 모두」는 투두 탭과 같이 `capSeriesEndDate`(시리즈를 이 날 전에 끝내고 이 날부터 지움).
    /// 이 할 일의 블록은 모든 날짜에서 지운다 (다른 날 블록 알림이 남지 않게)
    func deleteTodo(todoId: String, scope: TimeBlockTodoDeleteScope) async throws {
        if PlannerService.shared.selectedPlanner?.isReadOnly == true {
            throw TimeBlockError.readOnlyPlanner
        }
        guard let todo = fetchTodo(id: todoId) else { return }
        try deleteBlocks(ofTodo: todoId)
        if scope == .allFuture, let seriesId = todo.recurrenceId, let date = todo.date {
            await RecurringTodoManager.shared.capSeriesEndDate(seriesId: seriesId, beforeDate: date)
        } else {
            try await TodoService.shared.deleteTodo(id: todoId)
        }
        await refreshWidgetIfToday(todo.date)
    }

    private func deleteBlocks(ofTodo todoId: String) throws {
        let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.todoId == todoId })
        let items = (try? context.fetch(descriptor)) ?? []
        guard !items.isEmpty else { return }
        let ids = items.map(\.id)
        items.forEach { context.delete($0) }
        try saveContext()
        TimeBlockNotificationManager.shared.cancel(blockIds: ids)
    }

    func deleteBlock(id: String) throws {
        guard let item = fetchItem(id: id) else { return }
        context.delete(item)
        try saveContext()
        TimeBlockNotificationManager.shared.cancel(blockIds: [id])
    }

    // MARK: - 되돌리기

    /// 지우기 전 블록 모습
    func blockSnapshot(id: String) -> TimeBlockSnapshot? {
        fetchItem(id: id).map { TimeBlockSnapshot(item: $0) }
    }

    /// 이 할 일의 모든 날짜 블록 (할 일까지 삭제 전에 저장)
    func blockSnapshots(ofTodo todoId: String) -> [TimeBlockSnapshot] {
        let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.todoId == todoId })
        return ((try? context.fetch(descriptor)) ?? []).map { TimeBlockSnapshot(item: $0) }
    }

    /// 지운 블록 되살리기. 그 사이 같은 자리에 다른 블록이 생겼으면 그 블록은 건너뛴다.
    /// 하나도 못 살렸으면 `overlap`을 던진다
    func restoreBlocks(_ snapshots: [TimeBlockSnapshot]) throws {
        guard !snapshots.isEmpty else { return }
        var restored: [TimeBlockItem] = []
        for snapshot in snapshots {
            guard fetchItem(id: snapshot.id) == nil else { continue }
            do {
                try validate(
                    day: snapshot.day,
                    startMinute: snapshot.startMinute,
                    endMinute: snapshot.endMinute,
                    excludingId: nil
                )
            } catch {
                continue
            }
            let item = TimeBlockItem(
                id: snapshot.id,
                plannerId: snapshot.plannerId,
                todoId: snapshot.todoId,
                day: snapshot.day,
                startMinute: snapshot.startMinute,
                endMinute: snapshot.endMinute,
                alarmEnabled: snapshot.alarmEnabled,
                endAlarmEnabled: snapshot.endAlarmEnabled
            )
            item.isCompleted = snapshot.isCompleted
            item.plannedEndMinute = snapshot.plannedEndMinute
            item.createdAt = snapshot.createdAt
            context.insert(item)
            restored.append(item)
        }
        guard !restored.isEmpty else { throw TimeBlockError.overlap }
        try saveContext()
        restored.forEach { syncAlarm(for: $0) }
    }

    /// 「이후 반복 모두 삭제」 되돌리기 — 반복 끝 날짜·할 일을 먼저(`RecurringTodoManager`) 되살린 뒤 블록
    func restoreSeriesDelete(_ snapshot: RecurringSeriesCapSnapshot, blocks: [TimeBlockSnapshot]) async {
        await RecurringTodoManager.shared.restoreCap(snapshot)
        try? restoreBlocks(blocks)
        await refreshWidgetIfToday(.now)
    }

    /// 「할 일까지 삭제」 되돌리기 — 할 일을 먼저 되살린 뒤(투두 탭과 같은 `TodoService` 경로) 블록을 되살린다
    func restoreDeletedTodo(_ todo: Todo, blocks: [TimeBlockSnapshot]) async throws {
        try await TodoService.shared.restoreDeletedTodo(todo)
        try? restoreBlocks(blocks)
        await refreshWidgetIfToday(todo.date)
    }

    /// 기존 블록 알림을 한 번 정리하기 전에 쓰던 규칙: 메뉴가 꺼져 있으면 블록 설정과 상관없이 안 울렸다.
    /// 규칙이 바뀌어도 울리던 것만 울리게, 처음 한 번 블록 설정을 그때 메뉴 상태에 맞춘다
    /// (예: 메뉴 종료 알림이 꺼져 있었으면 모든 블록의 종료 알림을 끔). 이후로는 블록 설정만 따른다
    func migrateAlarmFlagsIfNeeded() {
        let key = "timeBlockAlarmFlagsMigratedV1"
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: key) else { return }
        let alarms = TimeBlockNotificationManager.shared
        let startOn = alarms.isGloballyEnabled
        let endOn = alarms.isEndGloballyEnabled
        let items = (try? context.fetch(FetchDescriptor<TimeBlockItem>())) ?? []
        for item in items {
            if !startOn { item.alarmEnabled = false }
            if !endOn { item.endAlarmEnabled = false }
        }
        do {
            try saveContext()
        } catch {
            return
        }
        defaults.set(true, forKey: key)
        resyncUpcomingAlarms()
    }

    /// 오늘 이후 블록 알림을 다시 맞춘다 (모든 플래너).
    /// 일과 시간이 새벽까지면 어제 블록이 아직 남았을 수 있어 어제부터 본다 (지난 알림은 예약 단계에서 걸러짐)
    func resyncUpcomingAlarms() {
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: .now)
        let fromDay = calendar.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart
        let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.day >= fromDay })
        for item in (try? context.fetch(descriptor)) ?? [] {
            syncAlarm(for: item)
        }
    }

    // MARK: - 할 일 (기존 TodoService 경유)

    /// 블록을 지금 끝낸 걸로 기록하고 완료한다. 원래 종료는 `plannedEndMinute`에 남긴다 (이미 있으면 처음 계획 그대로).
    /// - 진행 중(일찍 끝냄): 종료를 지금으로 줄임. 시작한 지 1분이 안 됐으면 1분짜리로
    /// - 끝난 뒤(늦게 끝냄): 종료를 지금으로 늘리고, 겹치는 뒤 블록만 5분 단위로 민다 (`extendBlock`)
    /// - Returns: 시각이 바뀐 블록들의 이전 시각 (되돌리기용, 바뀐 게 없으면 빈 배열)
    @discardableResult
    func finishBlockEarly(blockId: String, now: Date = .now) async throws -> [TimeBlockTimeChange] {
        guard let item = fetchItem(id: blockId) else { return [] }
        let nowMinute = TimeBlockLayout.minutesSince(day: item.day, until: now)
        let newEnd = max(item.startMinute + 1, nowMinute)
        var changes: [TimeBlockTimeChange] = []
        if newEnd < item.endMinute {
            changes = [TimeBlockTimeChange(item: item)]
            if item.plannedEndMinute == nil {
                item.plannedEndMinute = item.endMinute
            }
            item.endMinute = newEnd
            try saveContext()
        } else if newEnd > item.endMinute {
            let plannedEnd = item.plannedEndMinute ?? item.endMinute
            changes = try moveBlockPushingLater(blockId: blockId, startMinute: item.startMinute, endMinute: newEnd)
            item.plannedEndMinute = plannedEnd
            try saveContext()
        }
        try await toggleBlockCompletion(blockId: blockId)
        return changes
    }

    /// 완료를 푼 블록이 일찍 끝내 줄인 블록이면 원래 길이로. 비운 자리에 다른 블록이 들어와 겹치면 줄인 길이 그대로
    /// (그때는 원래 계획 값을 남겨 둔다). 저장은 부르는 쪽에서
    func restorePlannedEndIfPossible(_ item: TimeBlockItem) {
        guard !item.isCompleted, let planned = item.plannedEndMinute, planned > item.endMinute else { return }
        let others = fetchBlocks(day: item.day).filter { $0.id != item.id }
        guard !others.contains(where: { $0.overlaps(start: item.startMinute, end: planned) }) else { return }
        item.endMinute = planned
        item.plannedEndMinute = nil
    }

    /// 블록 체크 원. 그 블록만 완료/취소하고, 그날 이 할 일의 블록이 모두 완료면 할 일도 완료한다.
    /// 할 일 완료·취소는 투두 탭 체크와 같은 경로: 로컬 저장 → 알림 재예약 → SyncQueue(노션) → 위젯
    func toggleBlockCompletion(blockId: String) async throws {
        guard let item = fetchItem(id: blockId) else { return }
        if item.isBundleBlock {
            try await toggleBundleAll(item)
            return
        }
        let todoId = item.todoId
        let day = item.day
        let todoDescriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == todoId })
        guard let todoItem = try context.fetch(todoDescriptor).first else { return }
        var todo = todoItem.toTodo()

        let siblingDescriptor = FetchDescriptor<TimeBlockItem>(
            predicate: #Predicate { $0.todoId == todoId && $0.day == day }
        )
        let siblings = (try? context.fetch(siblingDescriptor)) ?? [item]

        let wasDone = todo.isCompleted || item.isCompleted
        if wasDone {
            // 할 일 전체가 완료였다면 다른 블록은 완료로 남기고 이 블록만 푼다
            if todo.isCompleted {
                siblings.forEach { $0.isCompleted = true }
            }
            item.isCompleted = false
        } else {
            item.isCompleted = true
        }
        restorePlannedEndIfPossible(item)
        try saveContext()

        let allDone = !siblings.isEmpty && siblings.allSatisfy(\.isCompleted)
        if allDone != todo.isCompleted {
            todo.isCompleted = allDone
            todo.completedAt = allDone ? .now : nil
            todo.markLocallyModified()
            try await TodoService.shared.updateTodo(todo)
            await refreshWidgetIfToday(todo.date)
        }
        // 완료한 블록 알림만 끄고, 같은 할 일의 남은 블록 알림은 유지
        for block in siblings {
            TimeBlockNotificationManager.shared.sync(block: TimeBlock(item: block), todo: todo)
        }
    }

    /// 블록 팝업에서 할 일 이름·카테고리·메모를 고친다. 투두 탭과 같은 `TodoService.updateTodo` 경로(노션 반영).
    /// 반복 할 일은 이 날 할 일만 바뀐다 (투두 탭 「이 항목만」과 같음). 빈 메모는 메모 없음
    func updateTodoDetails(todoId: String, title: String, categoryId: String?, memo: String) async throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let trimmedMemo = memo.trimmingCharacters(in: .whitespacesAndNewlines)
        let newMemo: String? = trimmedMemo.isEmpty ? nil : trimmedMemo
        try await updateTodo(id: todoId) { todo in
            guard todo.title != trimmed
                || todo.categoryId != categoryId
                || (todo.memo ?? "") != (newMemo ?? "") else { return false }
            todo.title = trimmed
            todo.categoryId = categoryId
            todo.memo = newMemo
            return true
        }
    }

    /// 할 일 하나를 읽어 고친 뒤 `TodoService.updateTodo`로 저장. change가 false면 저장하지 않음
    func updateTodo(id: String, change: (inout Todo) -> Bool) async throws {
        if PlannerService.shared.selectedPlanner?.isReadOnly == true {
            throw TimeBlockError.readOnlyPlanner
        }
        guard var todo = fetchTodo(id: id) else { return }
        guard change(&todo) else { return }
        todo.markLocallyModified()
        try await TodoService.shared.updateTodo(todo)
        await refreshWidgetIfToday(todo.date)
    }

    /// 새 할 일을 만들고 바로 블록에 넣는다. 할 일 생성은 투두 탭과 같은 `TodoService.saveTodo` 경로.
    func createTodoAndBlock(title: String, day: Date, startMinute: Int, endMinute: Int) async throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        if PlannerService.shared.selectedPlanner?.isReadOnly == true {
            throw TimeBlockError.readOnlyPlanner
        }
        let dayStart = Calendar.current.startOfDay(for: day)
        try validate(day: dayStart, startMinute: startMinute, endMinute: endMinute, excludingId: nil)
        let todo = Todo(
            title: trimmed,
            date: dayStart,
            plannerId: currentPlannerId,
            localModifiedAt: .now
        )
        try await TodoService.shared.saveTodo(todo)
        try createBlock(todoId: todo.id, day: dayStart, startMinute: startMinute, endMinute: endMinute)
        await refreshWidgetIfToday(dayStart)
    }

    // MARK: - 리포트용 집계

    /// 그날 완료한 블록 시간 합(분). 투두 탭 하루 리포트 카드용 — 현재 플래너만
    func completedMinutes(on day: Date) -> Int {
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return 0 }
        return usageSummary(ranges: [start..<end], labels: [""]).completedMinutes
    }

    /// 리포트 막대 구간(주간 = 하루씩, 월간 = 7일씩)별 시간 사용. 현재 플래너만.
    func usageSummary(ranges: [Range<Date>], labels: [String]) -> TimeBlockUsageSummary {
        guard let periodStart = ranges.first?.lowerBound, let periodEnd = ranges.last?.upperBound else {
            return .empty
        }
        let plannerId = currentPlannerId
        let descriptor = FetchDescriptor<TimeBlockItem>(
            predicate: #Predicate { $0.day >= periodStart && $0.day < periodEnd }
        )
        let blocks = ((try? context.fetch(descriptor)) ?? [])
            .filter { plannerId == nil || $0.plannerId == plannerId || $0.plannerId == nil }
        guard !blocks.isEmpty else { return .empty }

        let bundleById = TodoBundleService.shared.categoryIds(ids: blocks.compactMap(\.bundleId))
        let todoIds = Array(Set(blocks.map(\.todoId) + bundleById.values.flatMap { $0.todoIds }))
        let todoDescriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { todoIds.contains($0.id) })
        let todoById = Dictionary(
            ((try? context.fetch(todoDescriptor)) ?? []).map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        let categoryItems = (try? context.fetch(FetchDescriptor<CategoryItem>())) ?? []
        let categoryById = Dictionary(categoryItems.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        var completedByCategory: [String: Int] = [:]
        var plannedByCategory: [String: Int] = [:]
        var bucketMinutes: [[String: Int]] = Array(repeating: [:], count: ranges.count)
        var bucketPlanned: [[String: Int]] = Array(repeating: [:], count: ranges.count)
        var placed: [TimeBlockUsageSummary.PlacedBlock] = []

        func colorHex(_ key: String) -> String {
            categoryById[key]?.colorHex ?? TimeBlockUsageSummary.uncategorizedColorHex
        }

        for block in blocks {
            // 묶음 블록은 블록 하나로 세고, 카테고리는 묶음 카테고리
            let categoryId: String?
            let isTodoDone: Bool
            if let bundleId = block.bundleId {
                guard let bundle = bundleById[bundleId] else { continue }
                categoryId = bundle.categoryId
                let bundleTodos = bundle.todoIds.compactMap { todoById[$0] }
                isTodoDone = !bundleTodos.isEmpty && bundleTodos.allSatisfy(\.isCompleted)
            } else {
                guard let todo = todoById[block.todoId] else { continue }
                categoryId = todo.categoryId
                isTodoDone = todo.isCompleted
            }
            let minutes = max(block.endMinute - block.startMinute, 0)
            let key = categoryId.flatMap { categoryById[$0] != nil ? $0 : nil } ?? TimeBlockUsageSummary.uncategorizedKey
            plannedByCategory[key, default: 0] += minutes
            let bucketIndex = ranges.firstIndex(where: { $0.contains(block.day) })
            let isDone = isTodoDone || block.isCompleted
            if let bucketIndex {
                bucketPlanned[bucketIndex][key, default: 0] += minutes
                placed.append(.init(
                    id: block.id,
                    bucketIndex: bucketIndex,
                    startMinute: block.startMinute,
                    endMinute: block.endMinute,
                    colorHex: colorHex(key),
                    isCompleted: isDone
                ))
            }
            // 집중 시간 = 완료한 블록 시간 (같은 할 일의 블록 중 체크한 것만)
            guard isDone else { continue }
            completedByCategory[key, default: 0] += minutes
            if let bucketIndex {
                bucketMinutes[bucketIndex][key, default: 0] += minutes
            }
        }

        func name(_ key: String) -> String {
            categoryById[key]?.name ?? String(localized: "미분류")
        }
        /// 카테고리 정렬: 쓴 시간 많은 순, 미분류는 맨 뒤
        func sortKeys(_ keys: [String]) -> [String] {
            keys.sorted { lhs, rhs in
                if lhs == TimeBlockUsageSummary.uncategorizedKey { return false }
                if rhs == TimeBlockUsageSummary.uncategorizedKey { return true }
                return (completedByCategory[lhs] ?? 0, plannedByCategory[lhs] ?? 0)
                    > (completedByCategory[rhs] ?? 0, plannedByCategory[rhs] ?? 0)
            }
        }

        let orderedKeys = sortKeys(Array(plannedByCategory.keys))
        let buckets = ranges.indices.map { index in
            TimeBlockUsageSummary.Bucket(
                id: index,
                label: index < labels.count ? labels[index] : "",
                segments: orderedKeys.compactMap { key in
                    guard let minutes = bucketMinutes[index][key], minutes > 0 else { return nil }
                    return .init(id: key, colorHex: colorHex(key), minutes: minutes)
                },
                plannedMinutesByCategory: bucketPlanned[index]
            )
        }
        let categories = orderedKeys.map { key in
            TimeBlockUsageSummary.CategoryUsage(
                id: key,
                name: name(key),
                colorHex: colorHex(key),
                completedMinutes: completedByCategory[key] ?? 0,
                plannedMinutes: plannedByCategory[key] ?? 0
            )
        }
        return TimeBlockUsageSummary(
            completedMinutes: completedByCategory.values.reduce(0, +),
            plannedMinutes: plannedByCategory.values.reduce(0, +),
            buckets: buckets,
            categories: categories,
            blocks: placed
        )
    }

    // MARK: - 내부 도우미 (묶음 블록 확장 `TimeBlockService+Bundle`에서도 씀)

    func fetchBlocks(day dayStart: Date) -> [TimeBlock] {
        let plannerId = currentPlannerId
        let descriptor = FetchDescriptor<TimeBlockItem>(
            predicate: #Predicate { $0.day == dayStart },
            sortBy: [SortDescriptor(\.startMinute)]
        )
        let items = (try? context.fetch(descriptor)) ?? []
        return items
            .filter { plannerId == nil || $0.plannerId == plannerId || $0.plannerId == nil }
            .map { TimeBlock(item: $0) }
    }

    func fetchItem(id: String) -> TimeBlockItem? {
        let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.id == id })
        return try? context.fetch(descriptor).first
    }

    /// 겹침 금지·범위 검사
    func validate(day dayStart: Date, startMinute: Int, endMinute: Int, excludingId: String?) throws {
        // 끝은 다음 날 새벽까지 허용 (일과 시간이 자정을 넘는 경우). 블록 길이는 24시간 이하
        guard startMinute >= 0,
              endMinute <= TimeBlockDayRange.latestEndMinute,
              endMinute > startMinute,
              endMinute - startMinute <= TimeBlockLayout.minutesPerDay else {
            throw TimeBlockError.invalidRange
        }
        // 할 일이 다른 날·수집함으로 간 블록은 화면에 없으므로 빈 칸으로 친다
        let others = fetchBlocks(day: dayStart).filter { $0.id != excludingId && isTodoOnBlockDay($0) }
        if others.contains(where: { $0.overlaps(start: startMinute, end: endMinute) }) {
            throw TimeBlockError.overlap
        }
    }

    /// 투두 탭에서 할 일 완료를 풀었는데 블록 체크가 모두 남아 있으면(= 블록으로 완료했던 할 일) 블록 체크도 푼다.
    /// 그래야 두 화면이 어긋나지 않는다. 일부만 체크된 블록은 그대로 둔다.
    private func clearStaleBlockCompletion(_ blocks: [TimeBlock], todoById: [String: Todo]) -> [TimeBlock] {
        let staleTodoIds = Dictionary(grouping: blocks, by: \.todoId).compactMap { todoId, group -> String? in
            guard let todo = todoById[todoId], !todo.isCompleted,
                  group.allSatisfy(\.isCompleted) else { return nil }
            return todoId
        }
        guard !staleTodoIds.isEmpty else { return blocks }
        let stale = Set(staleTodoIds)
        var updatedById: [String: TimeBlock] = [:]
        for block in blocks where stale.contains(block.todoId) {
            guard let item = fetchItem(id: block.id) else { continue }
            item.isCompleted = false
            // 투두 탭에서 완료를 풀었을 때도 일찍 끝내 줄인 블록은 원래 길이로
            restorePlannedEndIfPossible(item)
            updatedById[block.id] = TimeBlock(item: item)
        }
        try? context.save()
        // 완료가 풀린 블록은 알림을 다시 맞춘다 (원래 길이로 돌아왔으면 종료 알림도 그 시각으로)
        for id in updatedById.keys {
            if let item = fetchItem(id: id) { syncAlarm(for: item) }
        }
        return blocks.map { block in
            guard stale.contains(block.todoId) else { return block }
            if let updated = updatedById[block.id] { return updated }
            var cleared = block
            cleared.isCompleted = false
            return cleared
        }
    }

    /// 다른 날로 옮겨진 할 일의 블록은 남기고(다시 돌아오면 보임), 삭제된 할 일의 블록만 지운다.
    private func removeBlocksOfDeletedTodos(_ candidates: [TimeBlock]) {
        var removed = false
        for block in candidates {
            let todoId = block.todoId
            let todoDescriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == todoId })
            let exists = ((try? context.fetchCount(todoDescriptor)) ?? 1) > 0
            guard !exists, let item = fetchItem(id: block.id) else { continue }
            context.delete(item)
            TimeBlockNotificationManager.shared.cancel(blockIds: [block.id])
            removed = true
        }
        if removed {
            try? context.save()
        }
    }

    func categoryInfoById() -> [String: (colorHex: String, icon: String)] {
        let plannerId = currentPlannerId
        let items = (try? context.fetch(FetchDescriptor<CategoryItem>())) ?? []
        var map: [String: (colorHex: String, icon: String)] = [:]
        for item in items where plannerId == nil || item.plannerId == plannerId || item.plannerId == nil {
            map[item.id] = (item.colorHex, item.icon)
        }
        return map
    }

    func fetchTodo(id: String) -> Todo? {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == id })
        return (try? context.fetch(descriptor).first)?.toTodo()
    }

    // MARK: - 다른 날로 옮긴 할 일의 블록 정리

    /// 할 일이 다른 날·수집함으로 가서 숨긴 블록과 숨긴 시각.
    /// 메모리에만 둔다 — 앱을 끄면 실행 취소도 사라지므로, 다음 실행 때는 바로 지운다
    private var movedHiddenSince: [String: Date] = [:]
    /// 숨긴 뒤 이 시간이 지나면 블록을 지운다. 그 안에 되돌리면 블록이 돌아온다
    /// (흔들어 되돌리기는 시간 제한이 없어서 1분이면 할 일만 돌아오고 블록은 없는 경우가 생김)
    static let movedBlockGraceSeconds: TimeInterval = 300

    /// 완료한 블록 중 오늘·지난 날 것 = 그날 집중한 기록 (리포트 「집중한 시간」에 들어감).
    /// 할 일이 다른 날·수집함으로 가도 지우지 않는다. 미래 블록·완료 안 한 블록은 예전처럼 정리한다
    static func isKeptRecord(day: Date, isCompleted: Bool, now: Date = .now) -> Bool {
        isCompleted && Calendar.current.startOfDay(for: day) <= Calendar.current.startOfDay(for: now)
    }

    static func isKeptRecord(_ block: TimeBlock) -> Bool {
        !block.isBundle && isKeptRecord(day: block.day, isCompleted: block.isCompleted)
    }

    /// 할 일이 원래 날을 떠난 블록: 처음 보면 숨기고, 5분이 지났으면 지운다.
    /// 단, 완료한 오늘·지난 블록은 기록이라 남긴다 (`isKeptRecord`).
    /// 숨겨 둔 사이 할 일이 돌아왔으면 블록도 다시 보이게 하되, 그 자리를 새 블록이 차지했으면 새 블록이 우선(돌아온 블록 삭제).
    /// - todoIds: nil이면 모든 블록을 본다
    /// - deleteUntrackedNow: 앱을 새로 켰을 때 true — 숨겨 둔 기록이 없으니 바로 지운다
    func reconcileMovedBlocks(todoIds: [String]? = nil, deleteUntrackedNow: Bool = false) {
        let items: [TimeBlockItem]
        if let todoIds {
            guard !todoIds.isEmpty else { return }
            // 이 할 일들이 든 묶음의 블록도 (묶음째 다른 날로 옮겼을 수 있음)
            let bundleBlockTodoIds = TodoBundleService.shared.bundleIds(containingAny: todoIds)
                .map { TimeBlockBundle.todoId(forBundle: $0) }
            let targetIds = todoIds + bundleBlockTodoIds
            let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { targetIds.contains($0.todoId) })
            items = (try? context.fetch(descriptor)) ?? []
        } else {
            items = (try? context.fetch(FetchDescriptor<TimeBlockItem>())) ?? []
        }
        guard !items.isEmpty else { return }

        let now = Date.now
        var toDelete: [TimeBlockItem] = []
        var startedHiding = false
        for item in items {
            // 지워진 할 일의 블록은 기존 경로(`removeBlocksOfDeletedTodos`)가, 사라진 묶음의 블록은 `bundleEntries`가 정리한다
            let movedOnDay: Date?
            if let bundleId = item.bundleId {
                guard let bundle = TodoBundleStore.shared.fetch(id: bundleId) else { continue }
                movedOnDay = bundle.day
            } else {
                guard let todo = fetchTodo(id: item.todoId) else { continue }
                movedOnDay = todo.date
            }
            if let date = movedOnDay, Calendar.current.isDate(date, inSameDayAs: item.day) {
                guard movedHiddenSince.removeValue(forKey: item.id) != nil else { continue }
                if isOccupiedByOtherBlock(item) {
                    toDelete.append(item)
                }
                continue
            }
            if Self.isKeptRecord(day: item.day, isCompleted: item.isCompleted) {
                movedHiddenSince.removeValue(forKey: item.id)
                continue
            }
            if let since = movedHiddenSince[item.id] {
                if now.timeIntervalSince(since) >= Self.movedBlockGraceSeconds {
                    toDelete.append(item)
                }
            } else if deleteUntrackedNow {
                toDelete.append(item)
            } else {
                movedHiddenSince[item.id] = now
                startedHiding = true
            }
        }

        if !toDelete.isEmpty {
            deleteMovedBlocks(toDelete)
        }
        if startedHiding {
            // 5분 뒤 한 번 더 정리 (앱이 뒤로 가 있었으면 다시 앞으로 올 때 `refreshAll`이 정리)
            let delay = Self.movedBlockGraceSeconds + 1
            Task { @MainActor in
                try? await Task.sleep(for: .seconds(delay))
                TimeBlockService.shared.reconcileMovedBlocks()
            }
        }
    }

    private func deleteMovedBlocks(_ items: [TimeBlockItem]) {
        let ids = items.map(\.id)
        for id in ids {
            movedHiddenSince.removeValue(forKey: id)
        }
        items.forEach { context.delete($0) }
        try? context.save()
        TimeBlockNotificationManager.shared.cancel(blockIds: ids)
    }

    /// 블록의 할 일이 아직 그 블록 날짜에 있는지 (= 화면에 보이는 블록)
    func isTodoOnBlockDay(_ block: TimeBlock) -> Bool {
        if let bundleId = block.bundleId {
            // 묶음째 다른 날로 옮긴 블록은 숨김 → 자리 차지 안 함
            guard let day = TodoBundleStore.shared.fetch(id: bundleId)?.day else { return false }
            return Calendar.current.isDate(day, inSameDayAs: block.day)
        }
        // 남겨 둔 기록 블록도 그날 화면에 보이므로 자리를 차지한다
        if Self.isKeptRecord(block) { return true }
        guard let date = fetchTodo(id: block.todoId)?.date else { return false }
        return Calendar.current.isDate(date, inSameDayAs: block.day)
    }

    /// 돌아온 블록 자리를 그날 보이는 다른 블록이 차지했는지
    private func isOccupiedByOtherBlock(_ item: TimeBlockItem) -> Bool {
        let itemId = item.id
        let dayStart = item.day
        let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.day == dayStart && $0.id != itemId })
        let others = ((try? context.fetch(descriptor)) ?? []).map { TimeBlock(item: $0) }
        return others.contains { other in
            movedHiddenSince[other.id] == nil
                && (other.plannerId == item.plannerId || other.plannerId == nil || item.plannerId == nil)
                && isTodoOnBlockDay(other)
                && other.overlaps(start: item.startMinute, end: item.endMinute)
        }
    }

    // MARK: - 알림 다시 맞추기 (할 일이 다른 화면에서 바뀌었을 때)

    /// 이 할 일들의 오늘 이후 블록 알림을 다시 맞춘다. 지워진 할 일이면 알림만 취소 (블록 정리는 그날 화면을 열 때)
    func resyncAlarms(todoIds: [String]) {
        guard !todoIds.isEmpty else { return }
        let today = Calendar.current.startOfDay(for: .now)
        let descriptor = FetchDescriptor<TimeBlockItem>(
            predicate: #Predicate { todoIds.contains($0.todoId) && $0.day >= today }
        )
        ((try? context.fetch(descriptor)) ?? []).forEach { syncAlarm(for: $0) }
        // 묶음에 든 할 일이면 그 묶음 블록도
        for bundleId in TodoBundleService.shared.bundleIds(containingAny: todoIds) {
            syncAlarms(ofBundle: bundleId, from: today)
        }
    }

    /// 오늘 이후 모든 블록 알림을 다시 맞춘다 (앱 켤 때·다시 앞으로 올 때 — 노션에서 바뀐 할 일 등 놓친 것 정리)
    func resyncAllUpcomingAlarms() {
        let today = Calendar.current.startOfDay(for: .now)
        let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.day >= today })
        let items = (try? context.fetch(descriptor)) ?? []
        let liveActivity = TimeBlockLiveActivityManager.shared
        liveActivity.beginFullResync()
        // 지운 블록·지난 날·먼 블록의 잠금화면 표시를 먼저 정리 (자리가 비어야 새로 예약됨)
        liveActivity.endActivitiesOutsideTargets()
        items.forEach { syncAlarm(for: $0) }
    }

    func syncAlarm(for item: TimeBlockItem) {
        if item.isBundleBlock {
            syncBundleAlarm(for: item)
            return
        }
        TimeBlockNotificationManager.shared.sync(block: TimeBlock(item: item), todo: fetchTodo(id: item.todoId))
    }

    func saveContext() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw TimeBlockError.saveFailed
        }
    }

    func refreshWidgetIfToday(_ date: Date?) async {
        guard let date, Calendar.current.isDateInToday(date) else { return }
        await WidgetDataProvider.shared.refreshTodayFromStore()
    }
}
