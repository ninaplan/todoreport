import Foundation
import SwiftData

/// 통계에 넣을 「미룬 일」 한 건 (그날 하루)
struct PostponedStatEntry {
    let todoId: String
    let title: String
    /// 미루기 전 날짜 (0시)
    let day: Date
    let categoryId: String?
    /// 할 일의 지금 날짜 (수집함이면 nil)
    let currentDate: Date?
}

/// 미룬 날 기록(`PostponeRecord`) 쓰기·읽기.
/// 기록은 스위치와 상관없이 늘 남기고, 통계에 넣을지는 `PostponeStatsSetting`이 정한다
/// (나중에 켜도 그동안 미룬 일이 바로 보이게).
final class PostponeStatsService {
    static let shared = PostponeStatsService()
    private init() {}

    private var context: ModelContext { PersistenceController.shared.context }

    // MARK: - 쓰기

    /// 할 일 날짜가 바뀔 때 (`TodoService.updateTodo`). 반복 할 일·수집함 오가기는 부르는 쪽에서 거른다.
    /// 저장(`save`)은 부르는 쪽이 한다.
    /// - 새 날짜와 그 뒤의 기록은 지운다: 앞으로 되돌리면(흔들어 되돌리기 포함) 그 사이 미룬 기록이 없어진다
    /// - 뒤 날짜로 옮기면 원래 날짜를 기록한다
    func recordDateChange(todoId: String, plannerId: String?, from oldDate: Date, to newDate: Date) {
        let calendar = Calendar.current
        let oldDay = calendar.startOfDay(for: oldDate)
        let newDay = calendar.startOfDay(for: newDate)

        let laterDescriptor = FetchDescriptor<PostponeRecord>(
            predicate: #Predicate { $0.todoId == todoId && $0.day >= newDay }
        )
        for record in (try? context.fetch(laterDescriptor)) ?? [] {
            context.delete(record)
        }

        guard newDay > oldDay else { return }
        let id = PostponeRecord.makeId(todoId: todoId, day: oldDay)
        let existingDescriptor = FetchDescriptor<PostponeRecord>(predicate: #Predicate { $0.id == id })
        guard ((try? context.fetch(existingDescriptor)) ?? []).isEmpty else { return }
        context.insert(PostponeRecord(todoId: todoId, plannerId: plannerId, day: oldDay))
    }

    // MARK: - 읽기

    /// 기간 안의 미룬 일. 지워진 할 일, 지금 그날에 있는 할 일(노션에서 되돌린 경우 등)은 뺀다.
    /// `plannerId`가 있으면 그 플래너(또는 플래너 없는) 할 일만 — 리포트 할 일 조회와 같은 규칙
    func entries(in range: Range<Date>, plannerId: String?) -> [PostponedStatEntry] {
        let start = range.lowerBound
        let end = range.upperBound
        let descriptor = FetchDescriptor<PostponeRecord>(
            predicate: #Predicate { $0.day >= start && $0.day < end }
        )
        let records = (try? context.fetch(descriptor)) ?? []
        guard !records.isEmpty else { return [] }

        let todoIds = Array(Set(records.map(\.todoId)))
        let todoDescriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { todoIds.contains($0.id) })
        let todosById = Dictionary(
            ((try? context.fetch(todoDescriptor)) ?? []).map { ($0.id, $0) },
            uniquingKeysWith: { first, _ in first }
        )

        let calendar = Calendar.current
        return records.compactMap { record in
            guard let todo = todosById[record.todoId] else { return nil }
            if let plannerId, todo.plannerId != plannerId, todo.plannerId != nil { return nil }
            if let date = todo.date, calendar.isDate(date, inSameDayAs: record.day) { return nil }
            return PostponedStatEntry(
                todoId: todo.id,
                title: todo.title,
                day: record.day,
                categoryId: todo.categoryId,
                currentDate: todo.date
            )
        }
        .sorted { $0.day < $1.day }
    }

    /// 하루 미룬 일 수 (투두 탭 하루 리포트 카드)
    func count(on day: Date, plannerId: String?, excludingCategoryIds hiddenIds: Set<String>) -> Int {
        let start = Calendar.current.startOfDay(for: day)
        guard let end = Calendar.current.date(byAdding: .day, value: 1, to: start) else { return 0 }
        return entries(in: start..<end, plannerId: plannerId).filter { entry in
            guard let categoryId = entry.categoryId else { return true }
            return !hiddenIds.contains(categoryId)
        }.count
    }

    // MARK: - 정리

    /// 지워진 할 일의 기록 정리 (앱 켤 때 1회).
    /// 삭제할 때 바로 지우지 않는 건 「실행 취소」로 할 일이 돌아오면 기록도 같이 살리려고.
    func purgeOrphans() {
        let records = (try? context.fetch(FetchDescriptor<PostponeRecord>())) ?? []
        guard !records.isEmpty else { return }
        let todoIds = Array(Set(records.map(\.todoId)))
        let todoDescriptor = FetchDescriptor<TodoItem>(predicate: #Predicate { todoIds.contains($0.id) })
        let existing = Set(((try? context.fetch(todoDescriptor)) ?? []).map(\.id))
        let orphans = records.filter { !existing.contains($0.todoId) }
        guard !orphans.isEmpty else { return }
        for record in orphans { context.delete(record) }
        do {
            try context.save()
        } catch {
            AppLogger.shared.error("PostponeStats", "고아 기록 정리 실패 \(error.localizedDescription)")
        }
    }

    /// 플래너를 지울 때 (저장은 부르는 쪽)
    func deleteAll(plannerId: String) {
        let descriptor = FetchDescriptor<PostponeRecord>(predicate: #Predicate { $0.plannerId == plannerId })
        for record in (try? context.fetch(descriptor)) ?? [] {
            context.delete(record)
        }
    }
}
