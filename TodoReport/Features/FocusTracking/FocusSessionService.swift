import Foundation
import SwiftData

/// 집중 측정 기록 창구. SwiftData 로컬 전용(`FocusSessionItem`), 노션·백엔드와 무관.
/// 한 번에 하나만 잰다: 새로 시작하면 재던 구간은 그 시각에 끝낸다.
final class FocusSessionService {
    static let shared = FocusSessionService()
    private init() {}

    /// 이보다 짧게 잰 구간은 실수로 보고 남기지 않는다 (▶ 누르자마자 ⏸)
    static let minimumSeconds: TimeInterval = 5

    private var context: ModelContext { PersistenceController.shared.context }

    // MARK: - 조회

    /// 지금 재는 중인 구간 (모든 플래너 중 하나)
    func runningSession() -> FocusSession? {
        var descriptor = FetchDescriptor<FocusSessionItem>(
            predicate: #Predicate { $0.endedAt == nil },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return (try? context.fetch(descriptor).first).map { FocusSession(item: $0) }
    }

    /// 그날(블록 날짜 기준) 측정 구간. plannerId가 있으면 그 플래너 것만
    func sessions(day: Date, plannerId: String?) -> [FocusSession] {
        let dayStart = Calendar.current.startOfDay(for: day)
        let descriptor = FetchDescriptor<FocusSessionItem>(
            predicate: #Predicate { $0.day == dayStart },
            sortBy: [SortDescriptor(\.startedAt)]
        )
        let items = (try? context.fetch(descriptor)) ?? []
        return items
            .filter { plannerId == nil || $0.plannerId == plannerId || $0.plannerId == nil }
            .map { FocusSession(item: $0) }
    }

    func sessions(blockId: String) -> [FocusSession] {
        let descriptor = FetchDescriptor<FocusSessionItem>(
            predicate: #Predicate { $0.blockId == blockId },
            sortBy: [SortDescriptor(\.startedAt)]
        )
        return ((try? context.fetch(descriptor)) ?? []).map { FocusSession(item: $0) }
    }

    // MARK: - 쓰기

    /// 블록 측정 시작. 이미 그 블록을 재는 중이면 그대로, 다른 블록을 재는 중이면 지금 끝낸다
    @discardableResult
    func start(
        blockId: String,
        todoId: String,
        plannerId: String?,
        day: Date,
        at now: Date = .now
    ) throws -> FocusSession {
        if let running = runningItem() {
            if running.blockId == blockId { return FocusSession(item: running) }
            close(running, at: now)
        }
        let item = FocusSessionItem(
            plannerId: plannerId,
            blockId: blockId,
            todoId: todoId,
            day: Calendar.current.startOfDay(for: day),
            startedAt: now
        )
        context.insert(item)
        try saveContext()
        return FocusSession(item: item)
    }

    /// 재는 중인 구간을 끝낸다 (멈춤·측정 끝내기·완료 공통). 끝낸 구간을 돌려준다 (너무 짧아 지웠으면 nil)
    @discardableResult
    func endRunning(at now: Date = .now) throws -> FocusSession? {
        guard let running = runningItem() else { return nil }
        let ended = close(running, at: now)
        try saveContext()
        return ended
    }

    /// 블록이 없어진 구간을 정리한다 (블록 삭제 뒤 실행 취소 기회가 지난 다음 — 앱을 새로 열 때).
    /// 재는 중인 구간은 건드리지 않는다 (재는 중 블록이 없어진 경우는 `FocusTracker`가 먼저 끝낸다)
    func purgeOrphans() {
        let blockIds = Set(((try? context.fetch(FetchDescriptor<TimeBlockItem>())) ?? []).map(\.id))
        let items = (try? context.fetch(FetchDescriptor<FocusSessionItem>())) ?? []
        var removed = false
        for item in items where item.endedAt != nil && !blockIds.contains(item.blockId) {
            context.delete(item)
            removed = true
        }
        if removed { try? context.save() }
    }

    func blockExists(id: String) -> Bool {
        let descriptor = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.id == id })
        return ((try? context.fetchCount(descriptor)) ?? 0) > 0
    }

    // MARK: - Private

    private func runningItem() -> FocusSessionItem? {
        var descriptor = FetchDescriptor<FocusSessionItem>(
            predicate: #Predicate { $0.endedAt == nil },
            sortBy: [SortDescriptor(\.startedAt, order: .reverse)]
        )
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    /// 구간 끝내기 (저장은 부르는 쪽). 너무 짧으면 지운다
    @discardableResult
    private func close(_ item: FocusSessionItem, at now: Date) -> FocusSession? {
        let end = max(now, item.startedAt)
        if end.timeIntervalSince(item.startedAt) < Self.minimumSeconds {
            context.delete(item)
            return nil
        }
        item.endedAt = end
        return FocusSession(item: item)
    }

    private func saveContext() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw FocusSessionError.saveFailed
        }
    }
}
