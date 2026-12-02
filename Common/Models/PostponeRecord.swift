import Foundation
import SwiftData

/// 할 일을 다른 날로 미룬 기록 (그날 하루). 「미룬 일도 완료율에 넣기」를 켠 플래너의 통계에만 쓴다.
/// 기기 전용 — 노션에 올리지 않는다. 할 일 저장 칸(`TodoItem`)은 건드리지 않으려고 따로 둔다.
@Model
final class PostponeRecord {
    /// `PostponeRecord.makeId(todoId:day:)` — 같은 할 일·같은 날은 하나만
    @Attribute(.unique) var id: String
    var todoId: String
    var plannerId: String?
    /// 미루기 전 날짜 (0시)
    var day: Date
    var createdAt: Date

    init(todoId: String, plannerId: String?, day: Date) {
        self.id = Self.makeId(todoId: todoId, day: day)
        self.todoId = todoId
        self.plannerId = plannerId
        self.day = day
        self.createdAt = .now
    }

    static func makeId(todoId: String, day: Date) -> String {
        "\(todoId)-\(Int(day.timeIntervalSince1970))"
    }
}
