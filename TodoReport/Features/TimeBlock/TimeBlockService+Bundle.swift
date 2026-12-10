import Foundation
import SwiftData

/// 묶음 블록 (할 일 묶음을 블록 하나에).
/// - 묶음 자체(이름·카테고리·할 일 목록)는 투두 탭과 같은 `TodoBundleService` → 어디서 고쳐도 같이 바뀐다
/// - 블록 시각·알림·이동·크기는 일반 블록과 같은 `TimeBlockItem` 경로 (`todoId` = "bundle:" + 묶음 id)
/// - 블록 완료 표시(`TimeBlockItem.isCompleted`)는 묶은 할 일이 모두 완료인지에 맞춘다
///   (나의 패턴 「집중 시간대」가 완료 블록을 이 칸으로 센다)
extension TimeBlockService {
    private var bundles: TodoBundleService { TodoBundleService.shared }

    // MARK: - 조회

    /// 이 블록에 들어간 할 일 id (일반 블록은 하나, 묶음은 여러 개)
    func todoIds(placedIn block: TimeBlock) -> [String] {
        guard let bundleId = block.bundleId else { return [block.todoId] }
        return TodoBundleStore.shared.fetch(id: bundleId)?.todoIds ?? []
    }

    /// 그날 묶음 블록을 화면용으로. 묶음이 사라졌으면(할 일이 다 빠짐·묶음 풀기) 블록도 지운다
    func bundleEntries(
        _ blocks: [TimeBlock],
        categories: [String: (colorHex: String, icon: String)]
    ) -> [TimeBlockEntry] {
        guard !blocks.isEmpty else { return [] }
        var entries: [TimeBlockEntry] = []
        var goneBlockIds: [String] = []
        var alarmItems: [TimeBlockItem] = []
        var changed = false
        var movedBlockTodoIds: [String] = []

        for block in blocks {
            // 묶음째 다른 날로 옮김 → 할 일 옮길 때처럼 숨기고 5분 뒤 삭제 (`reconcileMovedBlocks`)
            if let bundleId = block.bundleId,
               let bundleDay = TodoBundleStore.shared.fetch(id: bundleId)?.day,
               !Calendar.current.isDate(bundleDay, inSameDayAs: block.day) {
                movedBlockTodoIds.append(block.todoId)
                continue
            }
            guard let bundleId = block.bundleId, let info = bundles.info(id: bundleId) else {
                // 묶음이 방금 풀려 남은 할 일의 일반 블록이 됐으면 그대로 보여 준다 (`handleBundleDissolved`)
                if let converted = convertedEntry(blockId: block.id, categories: categories) {
                    entries.append(converted)
                } else {
                    goneBlockIds.append(block.id)
                }
                continue
            }
            var current = block
            if let item = fetchItem(id: block.id), item.isCompleted != info.isAllDone {
                item.isCompleted = info.isAllDone
                restorePlannedEndIfPossible(item)
                current = TimeBlock(item: item)
                alarmItems.append(item)
                changed = true
            }
            let category = info.categoryId.flatMap { categories[$0] }
            entries.append(TimeBlockEntry(
                block: current,
                title: info.displayTitle,
                isCompleted: info.isAllDone,
                categoryColorHex: category?.colorHex,
                categoryIcon: category?.icon,
                categoryId: category == nil ? nil : info.categoryId,
                bundle: info
            ))
        }

        for id in goneBlockIds {
            if let item = fetchItem(id: id), item.isBundleBlock {
                context.delete(item)
                changed = true
            }
        }
        if changed {
            try? context.save()
        }
        TimeBlockNotificationManager.shared.cancel(blockIds: goneBlockIds)
        alarmItems.forEach { syncAlarm(for: $0) }
        if !movedBlockTodoIds.isEmpty {
            reconcileMovedBlocks(todoIds: movedBlockTodoIds)
        }
        return entries
    }

    /// 고르기 창 맨 위에 보여 줄 그날 묶음들
    func fetchBundleOptions(for day: Date) -> [TodoBundleInfo] {
        bundles.infos(day: day)
    }

    /// 고르기 창: 그날 이미 블록에 넣은 묶음별 블록 시간 합계 (분). 없는 묶음은 키 없음
    func placedMinutesByBundle(for day: Date) -> [String: Int] {
        let dayStart = Calendar.current.startOfDay(for: day)
        var result: [String: Int] = [:]
        for block in fetchBlocks(day: dayStart) {
            guard let bundleId = block.bundleId else { continue }
            result[bundleId, default: 0] += block.durationMinutes
        }
        return result
    }

    /// 묶음 편집 팝업 「＋ 할 일 추가」 목록: 그날 할 일 중 이 묶음에 없는 것
    func fetchAddableTodos(blockId: String) async -> [TodoBundleTodo] {
        guard let item = fetchItem(id: blockId), let bundleId = item.bundleId else { return [] }
        let inBundle = Set(TodoBundleStore.shared.fetch(id: bundleId)?.todoIds ?? [])
        let todos = await TodoService.shared.fetchTodos(for: item.day)
        return placedLast(
            todos.filter { !inBundle.contains($0.id) },
            placed: placedTodoIds(day: item.day, excludingBlockId: blockId)
        )
    }

    /// 그날 다른 블록에 이미 들어간 할 일 (일반 블록의 할 일 + 묶음 블록 안 할 일). 이 블록은 뺀다
    func placedTodoIds(day: Date, excludingBlockId: String) -> Set<String> {
        let dayStart = Calendar.current.startOfDay(for: day)
        var ids: Set<String> = []
        for block in fetchBlocks(day: dayStart) where block.id != excludingBlockId {
            ids.formUnion(todoIds(placedIn: block))
        }
        return ids
    }

    /// 「할 일 추가」 목록: 블록에 안 넣은 할 일 먼저, 다른 블록에 넣은 할 일은 아래로 (각각 원래 순서)
    private func placedLast(_ todos: [Todo], placed: Set<String>) -> [TodoBundleTodo] {
        let free = todos.filter { !placed.contains($0.id) }
        let taken = todos.filter { placed.contains($0.id) }
        return (free + taken).map { TodoBundleTodo(id: $0.id, title: $0.title, isCompleted: $0.isCompleted) }
    }

    // MARK: - 만들기

    /// 고른 할 일들로 묶음을 새로 만들고(투두 탭에도 생김) 그 묶음을 블록에 넣는다
    func createBundleBlock(todoIds: [String], day: Date, startMinute: Int, endMinute: Int) throws {
        let dayStart = Calendar.current.startOfDay(for: day)
        // 묶음을 만들기 전에 자리부터 확인 (블록을 못 만들면 묶음만 남지 않게)
        try validate(day: dayStart, startMinute: startMinute, endMinute: endMinute, excludingId: nil)
        guard let bundleId = try bundles.create(todoIds: todoIds, title: "", day: dayStart) else { return }
        try createBlock(
            todoId: TimeBlockBundle.todoId(forBundle: bundleId),
            day: dayStart,
            startMinute: startMinute,
            endMinute: endMinute
        )
    }

    /// 이미 있는 묶음(투두 탭에서 만든 것 등)을 블록에 넣는다
    func placeBundle(bundleId: String, day: Date, startMinute: Int, endMinute: Int) throws {
        try createBlock(
            todoId: TimeBlockBundle.todoId(forBundle: bundleId),
            day: day,
            startMinute: startMinute,
            endMinute: endMinute
        )
    }

    // MARK: - 고치기 (묶음 자체를 고침 → 투두 탭에도 반영)

    func updateBundleDetails(blockId: String, title: String, categoryId: String?) throws {
        guard let bundleId = fetchItem(id: blockId)?.bundleId else { return }
        try bundles.update(id: bundleId, title: title, categoryId: categoryId)
        syncAlarms(ofBundle: bundleId)
    }

    func addTodoToBundle(blockId: String, todoId: String) throws {
        guard let bundleId = fetchItem(id: blockId)?.bundleId else { return }
        try bundles.add(todoId: todoId, to: bundleId)
        refreshBundleCompletion(bundleId: bundleId)
    }

    func addNewTodoToBundle(blockId: String, title: String) async throws {
        guard let bundleId = fetchItem(id: blockId)?.bundleId else { return }
        try await bundles.addNewTodo(title: title, to: bundleId)
        refreshBundleCompletion(bundleId: bundleId)
        await refreshWidgetIfToday(fetchItem(id: blockId)?.day)
    }

    func removeTodoFromBundle(blockId: String, todoId: String) throws {
        guard let bundleId = fetchItem(id: blockId)?.bundleId else { return }
        try bundles.remove(todoId: todoId, from: bundleId)
        refreshBundleCompletion(bundleId: bundleId)
    }

    // MARK: - 완료

    /// 묶음 블록 체크: 하나라도 남았으면 모두 완료, 모두 완료였으면 모두 취소
    func toggleBundleAll(_ item: TimeBlockItem) async throws {
        guard let bundleId = item.bundleId else { return }
        try await bundles.toggleAll(id: bundleId)
        refreshBundleCompletion(bundleId: bundleId)
        await refreshWidgetIfToday(item.day)
    }

    /// 묶음 안 할 일 하나 체크 (투두 탭 체크와 같은 경로)
    func toggleBundleTodo(blockId: String, todoId: String) async throws {
        guard let item = fetchItem(id: blockId), let bundleId = item.bundleId else { return }
        try await bundles.toggleTodo(id: todoId)
        refreshBundleCompletion(bundleId: bundleId)
        await refreshWidgetIfToday(item.day)
    }

    // MARK: - 알림

    /// 묶음 블록 알림: 제목은 묶음 이름, 묶은 할 일을 모두 끝냈으면 없음
    func syncBundleAlarm(for item: TimeBlockItem) {
        let manager = TimeBlockNotificationManager.shared
        guard let bundleId = item.bundleId,
              let bundleDay = TodoBundleStore.shared.fetch(id: bundleId)?.day,
              Calendar.current.isDate(bundleDay, inSameDayAs: item.day),
              let info = bundles.info(id: bundleId) else {
            // 묶음이 사라졌거나 다른 날로 옮겨 갔으면 알림 없음
            manager.cancel(blockIds: [item.id])
            return
        }
        manager.syncBundle(block: TimeBlock(item: item), title: info.displayTitle, isDone: info.isAllDone)
    }

    /// 이 묶음을 넣은 블록들의 알림 다시 맞추기 (이름이 바뀌면 알림 제목도)
    /// - day: 이 날 이후 블록만 (nil이면 전부)
    func syncAlarms(ofBundle bundleId: String, from day: Date? = nil) {
        for item in blockItems(ofBundle: bundleId) {
            if let day, item.day < day { continue }
            syncAlarm(for: item)
        }
    }

    /// 묶음이 풀렸을 때 (`TodoBundleNotice`): 하나 남은 할 일이 있으면 그 할 일의 일반 블록으로 바꾸고, 없으면 블록 삭제
    func handleBundleDissolved(bundleId: String, remainingTodoId: String?) {
        let items = blockItems(ofBundle: bundleId)
        guard !items.isEmpty else { return }
        let ids = items.map(\.id)
        for item in items {
            if let remainingTodoId {
                item.todoId = remainingTodoId
            } else {
                context.delete(item)
            }
        }
        try? context.save()
        if remainingTodoId == nil {
            TimeBlockNotificationManager.shared.cancel(blockIds: ids)
        } else {
            items.forEach { syncAlarm(for: $0) }
        }
    }

    /// 풀렸던 묶음이 되살아났을 때 (`TodoBundleNotice.didRestore`, 날짜 옮기기 되돌리기):
    /// 풀리면서 남은 할 일 블록이 된 그날 블록을 다시 묶음 블록으로
    func handleBundleRestored(bundleId: String, fromTodoId: String, day: Date) {
        let dayStart = Calendar.current.startOfDay(for: day)
        let descriptor = FetchDescriptor<TimeBlockItem>(
            predicate: #Predicate { $0.todoId == fromTodoId && $0.day == dayStart }
        )
        let items = (try? context.fetch(descriptor)) ?? []
        guard !items.isEmpty else { return }
        let bundleTodoId = TimeBlockBundle.todoId(forBundle: bundleId)
        items.forEach { $0.todoId = bundleTodoId }
        try? context.save()
        items.forEach { syncAlarm(for: $0) }
    }

    // MARK: - 일반 블록 → 묶음 블록 (편집 팝업 「할 일 추가」)

    /// 일반 블록에 더할 수 있는 할 일: 그날 할 일 중 이 블록 할 일 빼고
    func fetchAddableTodos(forSingleBlockId blockId: String) async -> [TodoBundleTodo] {
        guard let item = fetchItem(id: blockId), !item.isBundleBlock else { return [] }
        let blockTodoId = item.todoId
        let todos = await TodoService.shared.fetchTodos(for: item.day)
        return placedLast(
            todos.filter { $0.id != blockTodoId },
            placed: placedTodoIds(day: item.day, excludingBlockId: blockId)
        )
    }

    /// 일반 블록에 할 일을 더해 묶음 블록으로 바꾼다 (블록 자리·알림 그대로, 투두 탭에도 묶음이 생김).
    /// 블록 할 일이 투두 탭에서 다른 묶음에 있었으면 거기서 빠지고 [블록 할 일, 더한 할 일] 새 묶음 — 블록에 보이는 대로
    /// - Returns: 묶음 블록이 됐으면 true
    @discardableResult
    func addTodoToSingleBlock(blockId: String, todoId: String) throws -> Bool {
        guard let item = fetchItem(id: blockId), !item.isBundleBlock, item.todoId != todoId else { return false }
        guard let bundleId = try bundles.create(todoIds: [item.todoId, todoId], title: "", day: item.day) else {
            return false
        }
        // 묶으며 다른 묶음이 풀리면(알림) 블록 정리가 먼저 돌 수 있어 다시 읽는다
        guard let block = fetchItem(id: blockId) else { return false }
        block.todoId = TimeBlockBundle.todoId(forBundle: bundleId)
        block.isCompleted = bundles.info(id: bundleId)?.isAllDone ?? false
        try saveContext()
        syncAlarm(for: block)
        return true
    }

    /// 새 할 일을 그날에 만들고 일반 블록과 묶는다 (할 일 생성은 투두 탭과 같은 `TodoService.saveTodo`)
    @discardableResult
    func addNewTodoToSingleBlock(blockId: String, title: String) async throws -> Bool {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, let item = fetchItem(id: blockId), !item.isBundleBlock else { return false }
        let day = item.day
        let todo = Todo(
            title: trimmed,
            date: day,
            plannerId: item.plannerId ?? currentPlannerId,
            localModifiedAt: .now
        )
        try await TodoService.shared.saveTodo(todo)
        let converted = try addTodoToSingleBlock(blockId: blockId, todoId: todo.id)
        await refreshWidgetIfToday(day)
        return converted
    }

    // MARK: - 끌어서 묶기 (블록 위에 블록을 0.5초 올려 둔 뒤 놓기)

    /// 대상 블록 자리에 묶음 블록을 두고, 끌던 블록은 지운다.
    /// - 대상이 일반 블록: 그 할 일과 묶음 (할 일이 이미 묶음에 있으면 그 묶음에)
    /// - 대상이 묶음 블록: 그 묶음에 끌던 블록의 할 일(들)을 넣음
    /// - Returns: 되돌리기 기록 (묶을 게 없으면 nil — 아무것도 바뀌지 않음)
    func mergeBlocks(draggedId: String, targetId: String) throws -> TimeBlockMergeRecord? {
        guard draggedId != targetId,
              let dragged = fetchItem(id: draggedId),
              let target = fetchItem(id: targetId),
              Calendar.current.isDate(dragged.day, inSameDayAs: target.day) else { return nil }
        let day = Calendar.current.startOfDay(for: target.day)
        let mergeTarget: TodoBundleMergeTarget = target.bundleId.map { .bundle($0) } ?? .todo(target.todoId)
        if let draggedBundleId = dragged.bundleId, mergeTarget == .bundle(draggedBundleId) { return nil }
        let draggedTodoIds = todoIds(placedIn: TimeBlock(item: dragged))
        guard !draggedTodoIds.isEmpty else { return nil }

        let record = TimeBlockMergeRecord(
            day: day,
            bundles: bundles.snapshots(day: day),
            blocks: blockItems(onDay: day).map { TimeBlockSnapshot(item: $0) }
        )
        // 끌던 블록을 먼저 지운다 (묶음에서 빠지며 풀린다는 알림이 이 블록을 다른 블록으로 바꾸지 않게)
        context.delete(dragged)
        let bundleId: String?
        do {
            bundleId = try bundles.merge(todoIds: draggedTodoIds, into: mergeTarget, day: day)
        } catch {
            context.rollback()
            throw error
        }
        guard let bundleId else {
            context.rollback()
            return nil
        }
        TimeBlockNotificationManager.shared.cancel(blockIds: [draggedId])
        if let target = fetchItem(id: targetId) {
            target.todoId = TimeBlockBundle.todoId(forBundle: bundleId)
            target.isCompleted = bundles.info(id: bundleId)?.isAllDone ?? false
            try saveContext()
            syncAlarm(for: target)
        } else {
            try saveContext()
        }
        return record
    }

    /// 끌어서 묶기 되돌리기: 묶음과 블록을 묶기 전 모습으로
    func undoMerge(_ record: TimeBlockMergeRecord) throws {
        try bundles.restore(day: record.day, to: record.bundles)
        let current = Dictionary(
            blockItems(onDay: record.day).map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )
        var missing: [TimeBlockSnapshot] = []
        for snapshot in record.blocks {
            guard let item = current[snapshot.id] else {
                missing.append(snapshot)
                continue
            }
            item.todoId = snapshot.todoId
            item.startMinute = snapshot.startMinute
            item.endMinute = snapshot.endMinute
            item.isCompleted = snapshot.isCompleted
            item.plannedEndMinute = snapshot.plannedEndMinute
        }
        try saveContext()
        try restoreBlocks(missing)
        for snapshot in record.blocks {
            if let item = fetchItem(id: snapshot.id) { syncAlarm(for: item) }
        }
    }

    // MARK: - Private

    /// 그날 블록 (지금 플래너)
    private func blockItems(onDay day: Date) -> [TimeBlockItem] {
        let dayStart = Calendar.current.startOfDay(for: day)
        let plannerId = currentPlannerId
        let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.day == dayStart })
        return ((try? context.fetch(descriptor)) ?? [])
            .filter { plannerId == nil || $0.plannerId == plannerId || $0.plannerId == nil }
    }

    /// 일반 블록으로 바뀐 블록을 화면용으로 (할 일이 그 블록 날짜에 있을 때만)
    private func convertedEntry(
        blockId: String,
        categories: [String: (colorHex: String, icon: String)]
    ) -> TimeBlockEntry? {
        guard let item = fetchItem(id: blockId), !item.isBundleBlock,
              let todo = fetchTodo(id: item.todoId),
              let date = todo.date, Calendar.current.isDate(date, inSameDayAs: item.day) else { return nil }
        let category = todo.categoryId.flatMap { categories[$0] }
        return TimeBlockEntry(
            block: TimeBlock(item: item),
            title: todo.title,
            isCompleted: todo.isCompleted || item.isCompleted,
            categoryColorHex: category?.colorHex,
            categoryIcon: category?.icon,
            categoryId: todo.categoryId,
            memo: todo.memo,
            recurrenceId: todo.recurrenceId
        )
    }

    private func blockItems(ofBundle bundleId: String) -> [TimeBlockItem] {
        let todoId = TimeBlockBundle.todoId(forBundle: bundleId)
        let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.todoId == todoId })
        return (try? context.fetch(descriptor)) ?? []
    }

    /// 묶음을 넣은 블록들의 완료 표시를 할 일 완료에 맞추고 알림도 다시
    private func refreshBundleCompletion(bundleId: String) {
        let allDone = bundles.info(id: bundleId)?.isAllDone ?? false
        let items = blockItems(ofBundle: bundleId)
        var changed = false
        for item in items where item.isCompleted != allDone {
            item.isCompleted = allDone
            restorePlannedEndIfPossible(item)
            changed = true
        }
        if changed {
            try? context.save()
        }
        items.forEach { syncAlarm(for: $0) }
    }
}
