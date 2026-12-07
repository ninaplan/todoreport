import Foundation

/// 묶음 블록 = 할 일 묶음(`TodoBundleItem`, 투두 탭과 같은 묶음)을 가리키는 블록.
/// 블록 저장 칸은 그대로 두고 `TimeBlockItem.todoId`에 "bundle:" + 묶음 id를 넣는다
enum TimeBlockBundle {
    private static let todoIdPrefix = "bundle:"

    static func todoId(forBundle bundleId: String) -> String {
        todoIdPrefix + bundleId
    }

    /// 묶음 블록이면 묶음 id, 아니면 nil
    static func bundleId(fromTodoId todoId: String) -> String? {
        guard todoId.hasPrefix(todoIdPrefix) else { return nil }
        return String(todoId.dropFirst(todoIdPrefix.count))
    }
}

extension TimeBlockItem {
    /// 묶음 블록이면 묶음 id
    var bundleId: String? { TimeBlockBundle.bundleId(fromTodoId: todoId) }
    var isBundleBlock: Bool { bundleId != nil }
}
