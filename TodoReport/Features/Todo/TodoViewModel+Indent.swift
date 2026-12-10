import Foundation

/// 들여쓰기(→)로 묶을 대상 — 바로 위 일반 할 일, 또는 바로 위 묶음
enum TodoIndentTarget: Equatable {
    case todo(id: String, title: String)
    case bundle(id: String, title: String)

    var title: String {
        switch self {
        case .todo(_, let title), .bundle(_, let title): title
        }
    }
}

/// 노션 Tab처럼 들여 써서 묶기 (키보드 위 [→] [←]).
/// → = 바로 위 할 일과 새 묶음 / 바로 위가 묶음이면 그 묶음 끝에. ← = 묶음에서 빼기.
/// 저장은 묶음 기능 평소 함수(`TodoBundleService.create`·`add`·`remove`) 그대로
extension TodoViewModel {
    /// 「투두 추가」 줄의 → 대상: 목록에서 안 끝난 마지막 줄 (완료 할 일·다 끝낸 묶음은 건너뜀)
    func indentTargetForNewTodo() -> TodoIndentTarget? {
        for entry in listEntries.reversed() {
            switch entry {
            case .todo(let todo):
                if !todo.isCompleted { return .todo(id: todo.id, title: todo.title) }
            case .bundle(let info, _):
                if !info.isAllDone { return .bundle(id: info.id, title: info.displayTitle) }
            }
        }
        return nil
    }

    /// 이미 있는 할 일의 → 대상: 화면에서 바로 위 줄. 묶음 안 할 일·맨 위 할 일은 nil
    func indentTarget(above todoId: String) -> TodoIndentTarget? {
        var previous: TodoIndentTarget?
        for entry in listEntries {
            switch entry {
            case .todo(let todo):
                if todo.id == todoId { return previous }
                previous = .todo(id: todo.id, title: todo.title)
            case .bundle(let info, let children):
                if children.contains(where: { $0.id == todoId }) { return nil }
                previous = .bundle(id: info.id, title: info.displayTitle)
            }
        }
        return nil
    }

    func bundleIdContaining(todoId: String) -> String? {
        bundles.first { $0.todos.contains { $0.id == todoId } }?.id
    }

    /// → : 할 일을 대상과 묶는다
    /// - Returns: 들어간 묶음 id (실패하면 nil)
    @discardableResult
    func indent(todoId: String, into target: TodoIndentTarget) -> String? {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return nil }
        var bundleId: String?
        do {
            switch target {
            case .todo(let aboveId, _):
                // 이름은 기본 이름 (「첫 할 일 외 N개」) — 쓰는 흐름을 끊지 않게, 이름은 나중에 묶음 줄에서
                bundleId = try TodoBundleService.shared.create(todoIds: [aboveId, todoId], title: "", day: selectedDate)
            case .bundle(let id, _):
                try TodoBundleService.shared.add(todoIds: [todoId], to: id)
                bundleId = id
            }
        } catch {
            AppLogger.shared.error("TodoViewModel", "들여쓰기로 묶기 실패 \(error.localizedDescription)")
            showTodoSaveFailedAlert = true
        }
        refreshBundles()
        return bundleId
    }

    /// ← : 묶음에서 뺀다 (2개짜리면 묶음이 풀림)
    func outdent(todoId: String) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        guard let bundleId = bundleIdContaining(todoId: todoId) else { return }
        removeFromBundle(todoId: todoId, bundleId: bundleId)
    }

    /// 들여 쓴 채로 새 할 일 추가
    /// - Returns: 들어간 묶음 (다음 할 일도 여기에 들어감). 실패하면 nil
    func addTodoIndented(title: String, into target: TodoIndentTarget) async -> TodoIndentTarget? {
        guard let todoId = await addTodoAndWait(title: title) else { return nil }
        guard let bundleId = indent(todoId: todoId, into: target) else { return nil }
        let name = bundles.first { $0.id == bundleId }?.displayTitle ?? target.title
        return .bundle(id: bundleId, title: name)
    }
}
