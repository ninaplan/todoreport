import Foundation

/// 투두 탭 목록의 한 칸: 할 일 하나 또는 묶음 (묶음 줄 + 그 안 할 일들)
enum TodoListEntry: Identifiable {
    case todo(Todo)
    /// - children: 지금 목록에 보이는 묶음 안 할 일 (필터·완료 숨기기 적용, 묶음 순서 → 완료는 뒤)
    case bundle(TodoBundleInfo, children: [Todo])

    var id: String {
        switch self {
        case .todo(let todo): todo.id
        case .bundle(let info, _): "bundle-" + info.id
        }
    }
}

/// 「순서 바꾸기」 모드의 한 줄 (묶음은 묶음 줄 + 안쪽 할 일을 한 줄씩)
enum TodoReorderRow: Identifiable {
    case todo(Todo)
    case header(TodoBundleInfo)
    case child(Todo, bundleId: String)

    var id: String {
        switch self {
        case .todo(let todo): todo.id
        case .header(let info): "bundle-" + info.id
        case .child(let todo, _): todo.id
        }
    }

    /// 끌어 옮길 수 없는 줄 (완료한 할 일·다 끝낸 묶음)
    var isMoveDisabled: Bool {
        switch self {
        case .todo(let todo), .child(let todo, _): todo.isCompleted
        case .header(let info): info.isAllDone
        }
    }
}

/// 보이는 할 일 목록을 묶음 단위로 다시 짠다.
/// - 묶음도 할 일처럼 고정 → 일반 → 완료 구역에 들어가고, 고정·일반 안에서는 자기 자리(`sortOrder`, 없으면 첫 할 일 자리)
/// - 다 끝낸 묶음은 완료 구역 맨 앞
/// - 묶음 정보(이름·개수·완료)는 화면의 최신 할 일(`dayTodos`)로 다시 계산한다 → 체크하면 바로 반영
enum TodoBundleListBuilder {
    static func entries(visible: [Todo], dayTodos: [Todo], bundles: [TodoBundleInfo]) -> [TodoListEntry] {
        guard !bundles.isEmpty else { return visible.map { .todo($0) } }
        let dayTodoById = Dictionary(dayTodos.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })

        // 할 일 → 묶음 (한 할 일은 한 묶음에만; 혹시 겹치면 먼저 만든 묶음)
        var bundleIdByTodo: [String: String] = [:]
        var liveById: [String: TodoBundleInfo] = [:]
        var memberSortKeys: [String: Double] = [:]
        for bundle in bundles {
            let members = bundle.todos.compactMap { dayTodoById[$0.id] }
                .filter { bundleIdByTodo[$0.id] == nil }
            guard !members.isEmpty else { continue }
            members.forEach { bundleIdByTodo[$0.id] = bundle.id }
            memberSortKeys[bundle.id] = members.map(\.listSortKey).min()
            liveById[bundle.id] = TodoBundleInfo(
                id: bundle.id,
                customTitle: bundle.customTitle,
                categoryId: bundle.categoryId,
                todos: members.map { TodoBundleTodo(id: $0.id, title: $0.title, isCompleted: $0.isCompleted) },
                isPinned: bundle.isPinned,
                sortOrder: bundle.sortOrder
            )
        }

        var pinned: [(key: Double, entry: TodoListEntry)] = []
        var normal: [(key: Double, entry: TodoListEntry)] = []
        var completedBundles: [TodoListEntry] = []
        var completedTodos: [TodoListEntry] = []
        var emitted: Set<String> = []

        for todo in visible {
            guard let bundleId = bundleIdByTodo[todo.id], let info = liveById[bundleId] else {
                if todo.isCompleted {
                    completedTodos.append(.todo(todo))
                } else if todo.isPinned {
                    pinned.append((todo.listSortKey, .todo(todo)))
                } else {
                    normal.append((todo.listSortKey, .todo(todo)))
                }
                continue
            }
            guard !emitted.contains(bundleId) else { continue }
            emitted.insert(bundleId)
            let entry = TodoListEntry.bundle(info, children: children(of: info, visible: visible, bundleIdByTodo: bundleIdByTodo))
            let key = info.sortOrder ?? memberSortKeys[bundleId] ?? 0
            if info.isAllDone {
                completedBundles.append(entry)
            } else if info.isPinned {
                pinned.append((key, entry))
            } else {
                normal.append((key, entry))
            }
        }

        return sortedByKey(pinned) + sortedByKey(normal) + completedBundles + completedTodos
    }

    /// 「순서 바꾸기」 모드 줄 (묶음은 펼친 모양)
    static func reorderRows(entries: [TodoListEntry]) -> [TodoReorderRow] {
        entries.flatMap { entry -> [TodoReorderRow] in
            switch entry {
            case .todo(let todo):
                return [.todo(todo)]
            case .bundle(let info, let children):
                return [.header(info)] + children.map { .child($0, bundleId: info.id) }
            }
        }
    }

    /// 묶음의 목록 자리 값 (`sortOrder`, 없으면 그날 묶은 할 일 중 가장 앞 자리)
    static func sortKey(of info: TodoBundleInfo, dayTodos: [Todo]) -> Double {
        if let sortOrder = info.sortOrder { return sortOrder }
        let ids = Set(info.todos.map(\.id))
        return dayTodos.filter { ids.contains($0.id) }.map(\.listSortKey).min() ?? 0
    }

    /// 묶음 순서대로, 완료한 할 일은 뒤로
    private static func children(
        of info: TodoBundleInfo,
        visible: [Todo],
        bundleIdByTodo: [String: String]
    ) -> [Todo] {
        let order = Dictionary(info.todos.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
        return visible
            .filter { bundleIdByTodo[$0.id] == info.id }
            .sorted { lhs, rhs in
                if lhs.isCompleted != rhs.isCompleted { return !lhs.isCompleted }
                return (order[lhs.id] ?? 0) < (order[rhs.id] ?? 0)
            }
    }

    /// 자리 값 순 (같으면 원래 순서)
    private static func sortedByKey(_ items: [(key: Double, entry: TodoListEntry)]) -> [TodoListEntry] {
        items.enumerated()
            .sorted { ($0.element.key, $0.offset) < ($1.element.key, $1.offset) }
            .map(\.element.entry)
    }
}
