import Foundation

/// 묶음 공통 값·이름 규칙
enum TodoBundle {
    /// 묶으려면 할 일이 이만큼 있어야 한다
    static let minimumTodoCount = 2

    /// 이름을 안 쓰면 「첫 할 일 외 N개」 (하나만 남으면 그 할 일 이름)
    static func defaultTitle(todoTitles: [String]) -> String {
        guard let first = todoTitles.first else { return "" }
        let rest = todoTitles.count - 1
        guard rest > 0 else { return first }
        return String(localized: "\(first) 외 \(rest)개")
    }
}

/// 화면용 묶음 정보 (투두 탭·타임블록 공통)
struct TodoBundleInfo: Identifiable, Equatable {
    let id: String
    /// 사용자가 쓴 이름 (nil = 기본 이름)
    let customTitle: String?
    let categoryId: String?
    let todos: [TodoBundleTodo]
    var isPinned: Bool = false
    /// 투두 탭 목록 자리 (nil이면 첫 할 일 자리)
    var sortOrder: Double? = nil

    var doneCount: Int { todos.filter(\.isCompleted).count }
    var isAllDone: Bool { !todos.isEmpty && todos.allSatisfy(\.isCompleted) }
    var defaultTitle: String { TodoBundle.defaultTitle(todoTitles: todos.map(\.title)) }
    var displayTitle: String { customTitle ?? defaultTitle }
    /// 2/5. 할 일이 하나뿐이면 nil (0/1은 어색함)
    var progressText: String? { todos.count > 1 ? "\(doneCount)/\(todos.count)" : nil }
    /// 기본 이름이 「첫 할 일 외 N개」일 때 N (긴 이름이 잘려도 「외 N개」는 보이게 따로 그린다)
    var defaultTitleRestCount: Int? {
        guard customTitle == nil, todos.count > 1 else { return nil }
        return todos.count - 1
    }
}

/// 묶음 안의 할 일 한 줄
struct TodoBundleTodo: Identifiable, Equatable {
    let id: String
    let title: String
    let isCompleted: Bool
}

/// 묶음이 풀렸다는 신호 (할 일이 하나만 남음·「묶음 풀기」). 타임블록이 이 묶음을 넣은 블록을 정리한다
/// (하나 남았으면 그 할 일의 일반 블록으로, 아니면 삭제). 받는 쪽은 같은 스레드에서 바로 처리한다
enum TodoBundleNotice {
    static let didDissolve = Notification.Name("todoBundleDidDissolve")
    static let bundleIdKey = "bundleId"
    /// 하나 남은 할 일 id (「묶음 풀기」면 없음)
    static let remainingTodoIdKey = "remainingTodoId"

    static func postDissolved(bundleId: String, remainingTodoId: String?) {
        var info: [String: String] = [bundleIdKey: bundleId]
        info[remainingTodoIdKey] = remainingTodoId
        NotificationCenter.default.post(name: didDissolve, object: nil, userInfo: info)
    }

    /// 풀렸던 묶음이 되살아났다는 신호 (날짜 옮기기 되돌리기). 타임블록이 그날 `fromTodoId` 블록을 다시 묶음 블록으로 바꾼다
    static let didRestore = Notification.Name("todoBundleDidRestore")
    static let fromTodoIdKey = "fromTodoId"
    static let dayKey = "day"

    static func postRestored(bundleId: String, fromTodoId: String, day: Date) {
        let info: [String: Any] = [bundleIdKey: bundleId, fromTodoIdKey: fromTodoId, dayKey: day]
        NotificationCenter.default.post(name: didRestore, object: nil, userInfo: info)
    }
}
