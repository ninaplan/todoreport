import Foundation

/// 화면·로직용 측정 구간 값. 저장은 `FocusSessionItem`.
struct FocusSession: Identifiable, Equatable {
    let id: String
    var plannerId: String?
    var blockId: String
    var todoId: String
    var day: Date
    var startedAt: Date
    var endedAt: Date?

    var isRunning: Bool { endedAt == nil }

    /// 잰 시간(초). 재는 중이면 `now`까지
    func seconds(now: Date = .now) -> TimeInterval {
        max((endedAt ?? now).timeIntervalSince(startedAt), 0)
    }
}

extension FocusSession {
    init(item: FocusSessionItem) {
        self.init(
            id: item.id,
            plannerId: item.plannerId,
            blockId: item.blockId,
            todoId: item.todoId,
            day: item.day,
            startedAt: item.startedAt,
            endedAt: item.endedAt
        )
    }
}
