import Foundation
import SwiftData

/// 집중 측정 구간 하나. 로컬 전용 — 노션에 올리지 않는다.
/// ▶ 누른 때 = `startedAt`, ⏸·완료·측정 끝내기 = `endedAt`. `endedAt == nil`이면 지금 재는 중 (앱 전체에서 최대 1개).
/// 멈췄다 다시 재면 새 구간이 생긴다 → 한 블록의 실제 시간 = 구간 합.
/// 블록·할 일과는 id로만 연결한다 (블록·할 일 모델은 건드리지 않음).
@Model
final class FocusSessionItem {
    @Attribute(.unique) var id: String
    var plannerId: String?
    var blockId: String
    var todoId: String
    /// 블록이 속한 날의 0시. 자정을 넘겨 재도 시작 날짜(블록 날짜)에 넣는다
    var day: Date
    var startedAt: Date
    var endedAt: Date?
    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        plannerId: String?,
        blockId: String,
        todoId: String,
        day: Date,
        startedAt: Date,
        endedAt: Date? = nil
    ) {
        self.id = id
        self.plannerId = plannerId
        self.blockId = blockId
        self.todoId = todoId
        self.day = day
        self.startedAt = startedAt
        self.endedAt = endedAt
        self.createdAt = .now
    }
}
