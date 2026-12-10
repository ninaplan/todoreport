import Foundation

/// 투두 탭 할 일 묶음 (예: 「외출할 때」). 묶음 자체는 `TodoBundleService`(기기 전용, 타임블록 묶음 블록과 같은 묶음).
/// 완료는 할 일 하나하나를 기존 `toggleTodo`로 → 노션·위젯·알림 경로가 그대로다
extension TodoViewModel {
    /// 목록에 그릴 칸 (묶음 단위로 다시 짠 `filteredTodos`)
    var listEntries: [TodoListEntry] {
        TodoBundleListBuilder.entries(visible: filteredTodos, dayTodos: todosForSelectedDate, bundles: bundles)
    }

    /// 지금 날짜 묶음을 다시 읽는다 (그날을 떠난 할 일은 이때 묶음에서 빠진다)
    func refreshBundles() {
        bundles = TodoBundleService.shared.infos(day: selectedDate)
    }

    /// 이 묶음에 든 할 일 id (고르기 모드 「묶음에 추가」에서 빼고 보여 줄 때)
    func todoIds(inBundle id: String) -> Set<String> {
        Set(bundles.first { $0.id == id }?.todos.map(\.id) ?? [])
    }

    func createBundle(todoIds: [String], title: String) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        do {
            try TodoBundleService.shared.create(todoIds: todoIds, title: title, day: selectedDate)
        } catch {
            AppLogger.shared.error("TodoViewModel", "묶음 만들기 실패 \(error.localizedDescription)")
            showTodoSaveFailedAlert = true
        }
        refreshBundles()
    }

    func addToBundle(todoIds: [String], bundleId: String) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        do {
            try TodoBundleService.shared.add(todoIds: todoIds, to: bundleId)
        } catch {
            AppLogger.shared.error("TodoViewModel", "묶음에 추가 실패 \(error.localizedDescription)")
            showTodoSaveFailedAlert = true
        }
        refreshBundles()
    }

    func removeFromBundle(todoId: String, bundleId: String) {
        do {
            try TodoBundleService.shared.remove(todoId: todoId, from: bundleId)
        } catch {
            AppLogger.shared.error("TodoViewModel", "묶음에서 빼기 실패 \(error.localizedDescription)")
        }
        refreshBundles()
    }

    func renameBundle(id: String, title: String) {
        guard let bundle = bundles.first(where: { $0.id == id }) else { return }
        do {
            try TodoBundleService.shared.update(id: id, title: title, categoryId: bundle.categoryId)
        } catch {
            AppLogger.shared.error("TodoViewModel", "묶음 이름 바꾸기 실패 \(error.localizedDescription)")
        }
        refreshBundles()
    }

    /// 묶음 풀기 (할 일은 그대로, 묶음을 넣은 타임블록 블록은 다음에 열 때 사라짐)
    func dissolveBundle(id: String) {
        do {
            try TodoBundleService.shared.delete(id: id)
        } catch {
            AppLogger.shared.error("TodoViewModel", "묶음 풀기 실패 \(error.localizedDescription)")
        }
        refreshBundles()
    }

    func toggleBundlePin(_ bundle: TodoBundleInfo) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        do {
            try TodoBundleService.shared.setPinned(id: bundle.id, pinned: !bundle.isPinned)
        } catch {
            AppLogger.shared.error("TodoViewModel", "묶음 고정 실패 \(error.localizedDescription)")
        }
        refreshBundles()
    }

    // MARK: - 날짜 옮기기 (안 한 할 일만)

    /// 묶음 「내일하기」: 지금 보는 날 다음 날로 (할 일 줄 내일하기와 같은 기준)
    func moveBundleToTomorrow(_ bundle: TodoBundleInfo) {
        guard let nextDay = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) else { return }
        moveBundle(bundle, to: nextDay)
    }

    /// 묶음 날짜 바꾸기: 안 한 할 일만 옮긴다 (완료한 할 일은 그날에 남음, 나누기 규칙은 `TodoBundleService.moveIncompleteTodos`).
    /// 되돌리기는 흔들기·배너로 한 번에
    func moveBundle(_ bundle: TodoBundleInfo, to newDate: Date) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        guard !Calendar.current.isDate(newDate, inSameDayAs: selectedDate) else { return }
        let title = bundle.displayTitle
        // 안 한 할 일은 바로 목록에서 뺀다 (잔상 방지)
        removeFromListBeforeReload(ids: Set(bundle.todos.filter { !$0.isCompleted }.map(\.id)))
        Task { @MainActor in
            do {
                guard let record = try await TodoBundleService.shared.moveIncompleteTodos(id: bundle.id, to: newDate) else {
                    await fetchLocalTodos()
                    return
                }
                await fetchLocalTodos()
                refreshBundles()
                let count = record.movedTodos.count
                let dateText = newDate.formatted(.dateTime.month().day())
                AppUndoCenter.shared.register(
                    confirmTitle: String(localized: "'\(title)' 날짜를 원래대로 되돌릴까요?"),
                    bannerMessage: String(localized: "할 일 \(count)개를 \(dateText)로 옮겼어요.")
                ) { [weak self] in
                    // 지금 보는 날이 원래 날이 아니면 되돌아간 할 일을 먼저 뺀다 (잔상 방지)
                    if let self, !Calendar.current.isDate(record.bundle.day, inSameDayAs: self.selectedDate) {
                        self.removeFromListBeforeReload(ids: Set(record.movedTodos.map(\.id)))
                    }
                    await TodoBundleService.shared.undoMove(record)
                    await self?.fetchLocalTodos()
                    self?.refreshBundles()
                }
            } catch {
                AppLogger.shared.error("TodoViewModel", "묶음 날짜 옮기기 실패 \(error.localizedDescription)")
                showTodoSaveFailedAlert = true
                // 먼저 뺀 할 일을 저장소 기준으로 되살림
                await fetchLocalTodos()
                refreshBundles()
            }
        }
    }

    // MARK: - 순서 바꾸기 (묶음 포함)

    /// 「순서 바꾸기」 모드 줄 (묶음은 묶음 줄 + 안쪽 할 일)
    var reorderRows: [TodoReorderRow] {
        TodoBundleListBuilder.reorderRows(entries: listEntries)
    }

    /// 끌어 옮김 (`reorderRows` 기준 위치).
    /// - 놓은 자리가 어떤 묶음의 「묶음 줄 아래 ~ 마지막 할 일 위」면 그 묶음 안 (넣기·옮기기·묶음 안 순서)
    ///   → 고정돼 있던 할 일은 고정이 풀린다
    /// - 그 밖이면 바깥 줄: 묶음 안 할 일이었으면 묶음에서 빠지고(고정 없이), 바깥 줄 사이 자리 값의 가운데를 준다
    ///   (할 일·묶음 줄은 고정·일반 구역 안에서만)
    /// - Returns: 묶음에 넣거나 뺐으면 true (진동용)
    @discardableResult
    func moveRows(from source: IndexSet, to destination: Int) -> Bool {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return false }
        let rows = reorderRows
        guard source.count == 1, let sourceIndex = source.first, rows.indices.contains(sourceIndex) else { return false }
        let moving = rows[sourceIndex]
        guard !moving.isMoveDisabled else { return false }

        var reordered = rows
        reordered.remove(at: sourceIndex)
        let insertIndex = min(destination > sourceIndex ? destination - 1 : destination, reordered.count)
        reordered.insert(moving, at: insertIndex)

        // 묶음 줄은 늘 바깥 줄로만 움직인다
        if case .header(let info) = moving {
            moveOuter(moving, in: reordered, pinned: info.isPinned)
            return false
        }
        let movingTodo: Todo
        let fromBundleId: String?
        switch moving {
        case .todo(let todo):
            movingTodo = todo
            fromBundleId = nil
        case .child(let todo, let bundleId):
            movingTodo = todo
            fromBundleId = bundleId
        case .header:
            return false
        }

        if let targetBundleId = bundleId(around: insertIndex, in: reordered) {
            // 묶음 안에 놓음: 넣기·옮기기 → 놓은 자리 순서로
            let order = reordered.enumerated().compactMap { (index, row) -> String? in
                if index == insertIndex { return movingTodo.id }
                guard case .child(let todo, let id) = row, id == targetBundleId, todo.id != movingTodo.id else { return nil }
                return todo.id
            }
            do {
                if fromBundleId != targetBundleId {
                    try TodoBundleService.shared.add(todoIds: [movingTodo.id], to: targetBundleId)
                }
                try TodoBundleService.shared.reorderTodos(id: targetBundleId, visibleOrder: order)
            } catch {
                AppLogger.shared.error("TodoViewModel", "묶음에 넣기 실패 \(error.localizedDescription)")
            }
            unpinTodo(id: movingTodo.id)
            refreshBundles()
            return fromBundleId != targetBundleId
        }

        guard let fromBundleId else {
            moveOuter(moving, in: reordered, pinned: movingTodo.isPinned)
            return false
        }
        // 묶음 밖에 놓음: 묶음에서 빼고 그 자리의 일반 할 일로 (하나만 남으면 묶음이 풀림)
        do {
            try TodoBundleService.shared.remove(todoId: movingTodo.id, from: fromBundleId)
        } catch {
            AppLogger.shared.error("TodoViewModel", "묶음에서 빼기 실패 \(error.localizedDescription)")
        }
        unpinTodo(id: movingTodo.id)
        moveOuter(moving, in: reordered, pinned: false)
        refreshBundles()
        return true
    }

    /// 놓은 자리가 묶음 안이면 그 묶음 id: 바로 위가 그 묶음의 줄·할 일이고 바로 아래가 그 묶음 할 일일 때
    /// (마지막 할 일 바로 아래는 밖)
    private func bundleId(around index: Int, in rows: [TodoReorderRow]) -> String? {
        guard index > 0, index + 1 < rows.count else { return nil }
        guard case .child(_, let nextBundleId) = rows[index + 1] else { return nil }
        switch rows[index - 1] {
        case .header(let info) where info.id == nextBundleId:
            return nextBundleId
        case .child(_, let id) where id == nextBundleId:
            return nextBundleId
        default:
            return nil
        }
    }

    /// 바깥 줄(할 일·묶음 줄) 사이 자리: 같은 구역(고정·일반)의 위아래 이웃 자리 값 가운데
    private func moveOuter(_ moving: TodoReorderRow, in reordered: [TodoReorderRow], pinned movingPinned: Bool) {
        let outer = reordered.filter {
            if case .child = $0 { return $0.id == moving.id }
            return true
        }
        guard let position = outer.firstIndex(where: { $0.id == moving.id }) else { return }
        func isSameGroup(_ row: TodoReorderRow) -> Bool {
            !row.isMoveDisabled && isPinned(row) == movingPinned && row.id != moving.id
        }
        let previous = outer[..<position].last(where: isSameGroup)
        let next = outer[(position + 1)...].first(where: isSameGroup)
        let newOrder: Double
        switch (previous, next) {
        case let (prev?, nxt?): newOrder = (sortKey(of: prev) + sortKey(of: nxt)) / 2
        case let (prev?, nil): newOrder = sortKey(of: prev) + 60
        case let (nil, nxt?): newOrder = sortKey(of: nxt) - 60
        case (nil, nil): return
        }

        switch moving {
        case .todo(let todo), .child(let todo, _):
            guard newOrder != todo.listSortKey else { return }
            applyManualSortOrder(todoId: todo.id, order: newOrder)
        case .header(let info):
            do {
                try TodoBundleService.shared.setSortOrder(id: info.id, order: newOrder)
            } catch {
                AppLogger.shared.error("TodoViewModel", "묶음 순서 저장 실패 \(error.localizedDescription)")
            }
            refreshBundles()
        }
    }

    private func isPinned(_ row: TodoReorderRow) -> Bool {
        switch row {
        case .todo(let todo), .child(let todo, _): todo.isPinned
        case .header(let info): info.isPinned
        }
    }

    private func sortKey(of row: TodoReorderRow) -> Double {
        switch row {
        case .todo(let todo), .child(let todo, _): todo.listSortKey
        case .header(let info): TodoBundleListBuilder.sortKey(of: info, dayTodos: todosForSelectedDate)
        }
    }

    /// 묶음 체크 원: 하나라도 남았으면 모두 완료, 모두 완료였으면 모두 취소
    func toggleBundle(_ bundle: TodoBundleInfo) {
        let target = !bundle.isAllDone
        let memberIds = Set(bundle.todos.map(\.id))
        for todo in todosForSelectedDate where memberIds.contains(todo.id) && todo.isCompleted != target {
            toggleTodo(todo)
        }
    }
}
