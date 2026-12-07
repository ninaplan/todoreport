import Foundation
import SwiftData

/// 「미완료 모아보기」 목록 읽기 전용. 쓰기(날짜·완료·삭제)는 `TodoService` 평소 경로를 그대로 쓴다
/// → 노션 동기화·알림·위젯·미룬 기록(`trackPostpone`)·블록 정리가 투두 탭과 같다.
struct OverdueService {
    /// 오늘 전 날짜 + 미완료 + 반복 아님 + 지금 플래너 + 숨긴 카테고리 제외.
    /// 이 기기에 있는 할 일만 (노션에만 있고 앱에서 안 연 날짜는 없음 — 검색과 같은 한계)
    func fetchOverdueTodos(now: Date = .now) -> [Todo] {
        let today = Calendar.current.startOfDay(for: now)
        let distantFuture = Date.distantFuture
        let descriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate { ($0.date ?? distantFuture) < today && $0.isCompleted == false }
        )
        guard let items = try? PersistenceController.shared.context.fetch(descriptor) else { return [] }
        let plannerId = PlannerService.shared.selectedPlanner?.id
        let hiddenCategoryIds = Set(CategoryService.shared.store.filter(\.isHidden).map(\.id))
        return items.map { $0.toTodo() }.filter { todo in
            // 반복 할 일은 오늘로 옮기면 오늘 것과 2개가 됨 → 뺀다
            guard todo.recurrenceId == nil else { return false }
            if let plannerId, let todoPlanner = todo.plannerId, todoPlanner != plannerId { return false }
            if let categoryId = todo.categoryId, hiddenCategoryIds.contains(categoryId) { return false }
            return true
        }
    }
}
