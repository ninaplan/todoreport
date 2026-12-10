import Foundation
import SwiftData

/// 할 일 묶음 창구 (투두 탭·타임블록 공통).
/// - 묶음은 기기 전용(`TodoBundleItem`). 할 일 완료·생성은 `TodoService` 공개 API만 → 노션·알림·위젯 경로가 투두 탭과 같다
/// - 그날을 떠난(다른 날·수집함으로 옮긴, 지운) 할 일은 읽을 때 묶음에서 빼고, 하나만 남으면 묶음을 푼다
///   (묶음은 늘 2개 이상. 풀리면 `TodoBundleNotice` → 타임블록 묶음 블록은 남은 할 일의 블록이 됨)
final class TodoBundleService {
    static let shared = TodoBundleService()
    private init() {}

    private var context: ModelContext { PersistenceController.shared.context }
    private var store: TodoBundleStore { TodoBundleStore.shared }
    private var currentPlannerId: String? { PlannerService.shared.selectedPlanner?.id }

    /// 날짜를 옮기는 중인 묶음. 할 일 날짜를 하나씩 바꾸는 사이(그 사이 알림 정리 등이 묶음을 읽음)
    /// 「그날에 없는 할 일」로 보고 묶음을 풀지 않게 정리 검사에서 뺀다
    private var movingBundleIds: Set<String> = []

    // MARK: - 조회

    /// 묶음 하나 (정리 후). 없거나 비었으면 nil
    func info(id: String) -> TodoBundleInfo? {
        guard let item = store.fetch(id: id) else { return nil }
        let todos = cleanedTodos(item)
        saveQuietly()
        guard !todos.isEmpty else { return nil }
        return makeInfo(item, todos: todos)
    }

    /// 그날 묶음들 (정리 후, 만든 순서)
    func infos(day: Date) -> [TodoBundleInfo] {
        let dayStart = Calendar.current.startOfDay(for: day)
        let items = store.fetch(day: dayStart, plannerId: currentPlannerId)
        let result: [TodoBundleInfo] = items.compactMap { item in
            let todos = cleanedTodos(item)
            return todos.isEmpty ? nil : makeInfo(item, todos: todos)
        }
        saveQuietly()
        return result
    }

    /// 이 할 일들 중 하나라도 든 묶음 id
    func bundleIds(containingAny todoIds: [String]) -> [String] {
        store.bundleIds(containingAny: todoIds)
    }

    /// 묶음 카테고리 (리포트 집계용, 정리 없이 읽기만)
    func categoryIds(ids: [String]) -> [String: (categoryId: String?, todoIds: [String])] {
        store.fetch(ids: ids).mapValues { ($0.categoryId, $0.todoIds) }
    }

    // MARK: - 만들기·고치기

    /// 고른 할 일들로 묶음을 만든다. 이름이 비었거나 기본 이름과 같으면 기본 이름.
    /// 카테고리는 가장 많은 카테고리 (같으면 먼저 고른 할 일 것, 모두 미분류면 미분류)
    /// - Returns: 묶음 id (할 일이 2개 미만이면 nil)
    @discardableResult
    func create(todoIds: [String], title: String, day: Date) throws -> String? {
        try checkWritable()
        let dayStart = Calendar.current.startOfDay(for: day)
        let todos = todoIds.compactMap { fetchTodo(id: $0) }.filter { isOnDay($0, dayStart) }
        guard todos.count >= TodoBundle.minimumTodoCount else { return nil }
        // 한 할 일은 한 묶음에만 → 다른 묶음에서 옮겨 온다
        detach(todoIds: todos.map(\.id), day: dayStart, except: nil)
        let item = TodoBundleItem(
            plannerId: currentPlannerId,
            day: dayStart,
            customTitle: customTitle(from: title, todos: todos),
            categoryId: mostCommonCategoryId(todos),
            todoIds: todos.map(\.id)
        )
        // 처음 자리는 묶은 할 일 중 가장 앞 자리
        item.sortOrder = todos.map(\.listSortKey).min()
        store.insert(item)
        try save()
        return item.id
    }

    /// 이름·카테고리 고치기 (할 일은 그대로)
    func update(id: String, title: String, categoryId: String?) throws {
        guard let item = store.fetch(id: id) else { return }
        let todos = cleanedTodos(item)
        let newTitle = customTitle(from: title, todos: todos)
        guard newTitle != item.customTitle || categoryId != item.categoryId else { return }
        item.customTitle = newTitle
        item.categoryId = categoryId
        try save()
    }

    /// 그날 할 일을 묶음 끝에 넣는다 (이미 있으면 그대로). 다른 묶음에 있던 할 일은 옮겨 온다
    func add(todoId: String, to id: String) throws {
        try add(todoIds: [todoId], to: id)
    }

    func add(todoIds: [String], to id: String) throws {
        try checkWritable()
        guard let item = store.fetch(id: id) else { return }
        let newIds = todoIds.filter { todoId in
            !item.todoIds.contains(todoId) && (fetchTodo(id: todoId).map { isOnDay($0, item.day) } ?? false)
        }
        guard !newIds.isEmpty else { return }
        detach(todoIds: newIds, day: item.day, except: id)
        item.todoIds.append(contentsOf: newIds)
        try save()
    }

    /// 새 할 일을 그날에 만들고 묶음에 넣는다 (할 일 생성은 투두 탭과 같은 `TodoService.saveTodo`)
    func addNewTodo(title: String, to id: String) async throws {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        try checkWritable()
        guard let item = store.fetch(id: id) else { return }
        let todo = Todo(
            title: trimmed,
            date: item.day,
            plannerId: item.plannerId ?? currentPlannerId,
            localModifiedAt: .now
        )
        try await TodoService.shared.saveTodo(todo)
        try add(todoId: todo.id, to: id)
    }

    /// 투두 탭 고정
    func setPinned(id: String, pinned: Bool) throws {
        try checkWritable()
        guard let item = store.fetch(id: id), item.isPinned != pinned else { return }
        item.isPinned = pinned
        try save()
    }

    /// 투두 탭 목록 자리 (순서 바꾸기)
    func setSortOrder(id: String, order: Double) throws {
        try checkWritable()
        guard let item = store.fetch(id: id) else { return }
        item.sortOrder = order
        try save()
    }

    /// 묶음 안 순서 바꾸기. `visibleOrder`는 화면에 보이던 할 일의 새 순서 —
    /// 안 보이던 할 일(필터·완료 숨김)은 원래 자리 순서대로 그 뒤에 둔다
    func reorderTodos(id: String, visibleOrder: [String]) throws {
        try checkWritable()
        guard let item = store.fetch(id: id) else { return }
        let visible = visibleOrder.filter { item.todoIds.contains($0) }
        let hidden = item.todoIds.filter { !visible.contains($0) }
        let newIds = visible + hidden
        guard newIds != item.todoIds else { return }
        item.todoIds = newIds
        try save()
    }

    /// 묶음에서 빼기 (할 일은 그대로). 하나만 남으면 묶음이 풀린다
    func remove(todoId: String, from id: String) throws {
        guard let item = store.fetch(id: id) else { return }
        item.todoIds.removeAll { $0 == todoId }
        if item.todoIds.count < TodoBundle.minimumTodoCount {
            dissolve(item, remainingTodoId: item.todoIds.first)
        }
        try save()
    }

    /// 묶음 풀기 (할 일은 그대로, 이 묶음을 넣은 블록은 지워짐)
    func delete(id: String) throws {
        guard let item = store.fetch(id: id) else { return }
        dissolve(item, remainingTodoId: nil)
        try save()
    }

    // MARK: - 완료 (투두 탭 체크와 같은 경로)

    func toggleTodo(id todoId: String) async throws {
        try checkWritable()
        guard var todo = fetchTodo(id: todoId) else { return }
        todo.isCompleted.toggle()
        todo.completedAt = todo.isCompleted ? .now : nil
        todo.markLocallyModified()
        try await TodoService.shared.updateTodo(todo)
    }

    /// 묶음 전체: 하나라도 남았으면 모두 완료, 모두 완료였으면 모두 취소.
    /// - Returns: 바꾼 뒤 모두 완료인지
    @discardableResult
    func toggleAll(id: String) async throws -> Bool {
        try checkWritable()
        guard let item = store.fetch(id: id) else { return false }
        let todos = cleanedTodos(item)
        saveQuietly()
        guard !todos.isEmpty else { return false }
        let target = !todos.allSatisfy(\.isCompleted)
        for var todo in todos where todo.isCompleted != target {
            todo.isCompleted = target
            todo.completedAt = target ? .now : nil
            todo.markLocallyModified()
            try await TodoService.shared.updateTodo(todo)
        }
        return target
    }

    // MARK: - 날짜 옮기기 (안 한 할 일만)

    /// 묶음의 안 한 할 일을 다른 날로 옮긴다. 완료한 할 일은 원래 날에 남는다.
    /// - 완료가 없으면 묶음째 옮김 (같은 묶음, 날짜만). 원래 날 묶음 블록은 할 일 옮길 때처럼 숨김 → 5분 뒤 삭제 (타임블록이 처리)
    /// - 완료가 있으면 나눔: 원래 날 = 완료한 할 일 (하나면 묶음이 풀림 → 블록은 그 할 일 블록),
    ///   새 날 = 옮긴 할 일 묶음 (2개 이상일 때, 이름·카테고리·고정 그대로)
    /// 할 일 날짜는 `TodoService.updateTodo` 평소 경로 → 노션·알림·위젯·미룬 기록이 할 일 하나 옮길 때와 같다
    /// - Returns: 되돌리기 기록 (옮길 할 일이 없으면 nil)
    @discardableResult
    func moveIncompleteTodos(id: String, to newDay: Date) async throws -> TodoBundleMoveRecord? {
        try checkWritable()
        guard let item = store.fetch(id: id) else { return nil }
        let dayStart = Calendar.current.startOfDay(for: newDay)
        guard dayStart != item.day else { return nil }
        let todos = cleanedTodos(item)
        saveQuietly()
        let incomplete = todos.filter { !$0.isCompleted }
        guard !incomplete.isEmpty else { return nil }
        let completedIds = todos.filter(\.isCompleted).map(\.id)
        let snapshot = TodoBundleSnapshot(item)

        var newBundleId: String?
        var dissolvedRemainingTodoId: String?
        movingBundleIds.insert(id)
        defer {
            movingBundleIds.remove(id)
            if let newBundleId { movingBundleIds.remove(newBundleId) }
        }

        if completedIds.isEmpty {
            item.day = dayStart
        } else {
            if incomplete.count >= TodoBundle.minimumTodoCount {
                let newItem = TodoBundleItem(
                    plannerId: item.plannerId,
                    day: dayStart,
                    customTitle: item.customTitle,
                    categoryId: item.categoryId,
                    todoIds: incomplete.map(\.id)
                )
                newItem.isPinned = item.isPinned
                store.insert(newItem)
                newBundleId = newItem.id
                movingBundleIds.insert(newItem.id)
            }
            item.todoIds = completedIds
            if completedIds.count < TodoBundle.minimumTodoCount {
                dissolvedRemainingTodoId = completedIds.first
                dissolve(item, remainingTodoId: completedIds.first)
            }
        }
        try save()

        for todo in incomplete {
            var moved = todo
            TodoScheduledTime.applyingDateChange(to: &moved, newDate: dayStart)
            moved.markLocallyModified()
            try await TodoService.shared.updateTodo(moved)
        }
        return TodoBundleMoveRecord(
            bundle: snapshot,
            newBundleId: newBundleId,
            dissolvedRemainingTodoId: dissolvedRemainingTodoId,
            movedTodos: incomplete
        )
    }

    /// `moveIncompleteTodos` 되돌리기: 새 날 묶음을 지우고, 원래 묶음(같은 id)과 할 일 날짜를 되살린다
    func undoMove(_ record: TodoBundleMoveRecord) async {
        let snapshot = record.bundle
        movingBundleIds.insert(snapshot.id)
        defer { movingBundleIds.remove(snapshot.id) }

        if let newBundleId = record.newBundleId, let newItem = store.fetch(id: newBundleId) {
            dissolve(newItem, remainingTodoId: nil)
        }
        var recreated = false
        if let item = store.fetch(id: snapshot.id) {
            item.day = snapshot.day
            item.todoIds = snapshot.todoIds
        } else {
            let item = TodoBundleItem(
                id: snapshot.id,
                plannerId: snapshot.plannerId,
                day: snapshot.day,
                customTitle: snapshot.customTitle,
                categoryId: snapshot.categoryId,
                todoIds: snapshot.todoIds
            )
            item.isPinned = snapshot.isPinned
            item.sortOrder = snapshot.sortOrder
            item.createdAt = snapshot.createdAt
            store.insert(item)
            recreated = true
        }
        saveQuietly()
        if recreated, let todoId = record.dissolvedRemainingTodoId {
            // 풀리면서 그 할 일 블록이 된 블록을 다시 묶음 블록으로
            TodoBundleNotice.postRestored(bundleId: snapshot.id, fromTodoId: todoId, day: snapshot.day)
        }

        for original in record.movedTodos {
            var restored = original
            restored.markLocallyModified()
            try? await TodoService.shared.updateTodo(restored)
        }
    }

    // MARK: - 끌어서 묶기 (투두 탭·타임블록 공통)

    /// 그날 묶음 모습 (끌어서 묶기 되돌리기용)
    func snapshots(day: Date) -> [TodoBundleSnapshot] {
        let dayStart = Calendar.current.startOfDay(for: day)
        return store.fetch(day: dayStart, plannerId: currentPlannerId).map(TodoBundleSnapshot.init)
    }

    /// 끌어 놓은 할 일들을 대상과 묶는다.
    /// - 대상이 할 일: 그 할 일이 이미 묶음에 있으면 그 묶음에, 아니면 [대상, 끌어 온 할 일] 새 묶음 (기본 이름)
    /// - 대상이 묶음: 그 묶음 끝에
    /// 끌어 온 할 일이 다른 묶음에 있었으면 거기서 빠진다 (하나 남으면 그 묶음은 풀림)
    /// - Returns: 들어간 묶음 id (묶을 게 없으면 nil)
    @discardableResult
    func merge(todoIds: [String], into target: TodoBundleMergeTarget, day: Date) throws -> String? {
        try checkWritable()
        let dayStart = Calendar.current.startOfDay(for: day)
        switch target {
        case .bundle(let bundleId):
            let ids = todoIds.filter { !(store.fetch(id: bundleId)?.todoIds.contains($0) ?? true) }
            guard !ids.isEmpty, store.fetch(id: bundleId) != nil else { return nil }
            try add(todoIds: ids, to: bundleId)
            return bundleId
        case .todo(let targetTodoId):
            let ids = todoIds.filter { $0 != targetTodoId }
            guard !ids.isEmpty else { return nil }
            if let bundleId = store.fetch(day: dayStart, plannerId: currentPlannerId)
                .first(where: { $0.todoIds.contains(targetTodoId) })?.id {
                return try merge(todoIds: ids, into: .bundle(bundleId), day: dayStart)
            }
            return try create(todoIds: [targetTodoId] + ids, title: "", day: dayStart)
        }
    }

    /// 끌어서 묶기 되돌리기: 그날 묶음을 `snapshots` 모습으로 (그 뒤 생긴 묶음은 지우고, 풀린 묶음은 같은 id로 되살림)
    func restore(day: Date, to snapshots: [TodoBundleSnapshot]) throws {
        let dayStart = Calendar.current.startOfDay(for: day)
        let keepIds = Set(snapshots.map(\.id))
        for item in store.fetch(day: dayStart, plannerId: currentPlannerId) where !keepIds.contains(item.id) {
            dissolve(item, remainingTodoId: nil)
        }
        for snapshot in snapshots {
            if let item = store.fetch(id: snapshot.id) {
                item.todoIds = snapshot.todoIds
                item.customTitle = snapshot.customTitle
                item.categoryId = snapshot.categoryId
                item.isPinned = snapshot.isPinned
                item.sortOrder = snapshot.sortOrder
            } else {
                let item = TodoBundleItem(
                    id: snapshot.id,
                    plannerId: snapshot.plannerId,
                    day: snapshot.day,
                    customTitle: snapshot.customTitle,
                    categoryId: snapshot.categoryId,
                    todoIds: snapshot.todoIds
                )
                item.isPinned = snapshot.isPinned
                item.sortOrder = snapshot.sortOrder
                item.createdAt = snapshot.createdAt
                store.insert(item)
            }
        }
        try save()
    }

    // MARK: - Private

    /// 그날 다른 묶음에서 이 할 일들을 뺀다 (비면 그 묶음은 지움). 저장은 부르는 쪽에서
    private func detach(todoIds: [String], day: Date, except: String?) {
        let ids = Set(todoIds)
        for item in store.fetch(day: day, plannerId: currentPlannerId) where item.id != except {
            guard !ids.isDisjoint(with: item.todoIds) else { continue }
            item.todoIds.removeAll { ids.contains($0) }
            if item.todoIds.count < TodoBundle.minimumTodoCount {
                dissolve(item, remainingTodoId: item.todoIds.first)
            }
        }
    }

    /// 그날에 아직 있는 할 일만 남긴다 (묶은 순서). 바뀌면 칸을 고치고, 하나 이하면 묶음을 풀고 빈 목록. 저장은 부르는 쪽에서
    private func cleanedTodos(_ item: TodoBundleItem) -> [Todo] {
        if movingBundleIds.contains(item.id) {
            return item.todoIds.compactMap { fetchTodo(id: $0) }
        }
        let todos = item.todoIds.compactMap { fetchTodo(id: $0) }.filter { isOnDay($0, item.day) }
        guard todos.count >= TodoBundle.minimumTodoCount else {
            dissolve(item, remainingTodoId: todos.first?.id)
            return []
        }
        let ids = todos.map(\.id)
        if ids != item.todoIds {
            item.todoIds = ids
        }
        return todos
    }

    /// 묶음 기록을 지우고 알린다 (타임블록이 바로 블록을 정리). 저장은 부르는 쪽에서
    private func dissolve(_ item: TodoBundleItem, remainingTodoId: String?) {
        let id = item.id
        store.delete(item)
        TodoBundleNotice.postDissolved(bundleId: id, remainingTodoId: remainingTodoId)
    }

    private func makeInfo(_ item: TodoBundleItem, todos: [Todo]) -> TodoBundleInfo {
        TodoBundleInfo(
            id: item.id,
            customTitle: item.customTitle,
            categoryId: item.categoryId,
            todos: todos.map { TodoBundleTodo(id: $0.id, title: $0.title, isCompleted: $0.isCompleted) },
            isPinned: item.isPinned,
            sortOrder: item.sortOrder
        )
    }

    private func isOnDay(_ todo: Todo, _ day: Date) -> Bool {
        guard let date = todo.date else { return false }
        return Calendar.current.isDate(date, inSameDayAs: day)
    }

    /// 빈 이름·기본 이름과 같은 이름은 nil (= 기본 이름을 계속 따라감)
    private func customTitle(from title: String, todos: [Todo]) -> String? {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return trimmed == TodoBundle.defaultTitle(todoTitles: todos.map(\.title)) ? nil : trimmed
    }

    /// 가장 많은 카테고리. 같으면 먼저 나온 것. 미분류는 세지 않는다
    private func mostCommonCategoryId(_ todos: [Todo]) -> String? {
        var counts: [String: Int] = [:]
        var order: [String] = []
        for todo in todos {
            guard let id = todo.categoryId else { continue }
            if counts[id] == nil { order.append(id) }
            counts[id, default: 0] += 1
        }
        var best: String?
        var bestCount = 0
        for id in order {
            let count = counts[id] ?? 0
            if count > bestCount {
                best = id
                bestCount = count
            }
        }
        return best
    }

    private func fetchTodo(id: String) -> Todo? {
        let descriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == id })
        return (try? context.fetch(descriptor).first)?.toTodo()
    }

    private func checkWritable() throws {
        if PlannerService.shared.selectedPlanner?.isReadOnly == true {
            throw TodoBundleError.readOnlyPlanner
        }
    }

    private func save() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw TodoBundleError.saveFailed
        }
    }

    private func saveQuietly() {
        guard context.hasChanges else { return }
        try? context.save()
    }
}

enum TodoBundleError: Error, Equatable {
    /// 읽기 전용(구독 만료) 플래너
    case readOnlyPlanner
    case saveFailed
}

/// 끌어서 묶을 대상
enum TodoBundleMergeTarget: Equatable {
    /// 이 할 일과 묶기 (이미 묶음에 있으면 그 묶음에)
    case todo(String)
    /// 이 묶음에 넣기
    case bundle(String)
}

/// 묶음 날짜 옮기기 전 모습 (되돌리기용)
struct TodoBundleSnapshot {
    let id: String
    let plannerId: String?
    let day: Date
    let customTitle: String?
    let categoryId: String?
    let todoIds: [String]
    let isPinned: Bool
    let sortOrder: Double?
    let createdAt: Date

    init(_ item: TodoBundleItem) {
        id = item.id
        plannerId = item.plannerId
        day = item.day
        customTitle = item.customTitle
        categoryId = item.categoryId
        todoIds = item.todoIds
        isPinned = item.isPinned
        sortOrder = item.sortOrder
        createdAt = item.createdAt
    }
}

/// `TodoBundleService.moveIncompleteTodos` 결과 (되돌리기용)
struct TodoBundleMoveRecord {
    let bundle: TodoBundleSnapshot
    /// 나눴을 때 새 날에 만든 묶음
    let newBundleId: String?
    /// 원래 묶음이 풀리며 남은 완료 할 일 (블록이 그 할 일 블록이 됨)
    let dissolvedRemainingTodoId: String?
    /// 옮기기 전 할 일
    let movedTodos: [Todo]
}
