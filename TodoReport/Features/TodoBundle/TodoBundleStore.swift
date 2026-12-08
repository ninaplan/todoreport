import Foundation
import SwiftData

/// 묶음(`TodoBundleItem`) 읽기·쓰기. 저장(save)은 부르는 쪽(`TodoBundleService`)이 한 번에 한다
final class TodoBundleStore {
    static let shared = TodoBundleStore()
    private init() {}

    private var context: ModelContext { PersistenceController.shared.context }

    func fetch(id: String) -> TodoBundleItem? {
        let descriptor = FetchDescriptor<TodoBundleItem>(predicate: #Predicate { $0.id == id })
        return try? context.fetch(descriptor).first
    }

    func fetch(ids: [String]) -> [String: TodoBundleItem] {
        guard !ids.isEmpty else { return [:] }
        let descriptor = FetchDescriptor<TodoBundleItem>(predicate: #Predicate { ids.contains($0.id) })
        let items = (try? context.fetch(descriptor)) ?? []
        return Dictionary(items.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    /// 그날 묶음 (만든 순서)
    func fetch(day dayStart: Date, plannerId: String?) -> [TodoBundleItem] {
        let descriptor = FetchDescriptor<TodoBundleItem>(
            predicate: #Predicate { $0.day == dayStart },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        let items = (try? context.fetch(descriptor)) ?? []
        return items.filter { plannerId == nil || $0.plannerId == plannerId || $0.plannerId == nil }
    }

    /// 이 할 일들 중 하나라도 들어 있는 묶음 id.
    /// 배열 칸은 조건 검색이 안 돼서 전부 읽는다 (묶음 수는 많지 않음)
    func bundleIds(containingAny todoIds: [String]) -> [String] {
        guard !todoIds.isEmpty else { return [] }
        let wanted = Set(todoIds)
        let items = (try? context.fetch(FetchDescriptor<TodoBundleItem>())) ?? []
        return items.filter { !wanted.isDisjoint(with: $0.todoIds) }.map(\.id)
    }

    /// 전체 묶음 (이름 기록을 처음 채울 때 한 번)
    func fetchAll() -> [TodoBundleItem] {
        (try? context.fetch(FetchDescriptor<TodoBundleItem>())) ?? []
    }

    func insert(_ item: TodoBundleItem) {
        context.insert(item)
    }

    func delete(_ item: TodoBundleItem) {
        context.delete(item)
    }
}
