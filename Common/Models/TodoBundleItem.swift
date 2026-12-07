import Foundation
import SwiftData

/// 할 일 묶음 (그날 할 일 몇 개를 한 이름으로, 예: 「외출할 때」). 기기 전용 — 노션에 올리지 않는다.
/// 할 일 저장 칸(`TodoItem`)은 건드리지 않으려고 따로 둔다. 투두 탭 묶음과 타임블록 묶음 블록이 같은 묶음을 쓴다
/// (묶음 블록의 `TimeBlockItem.todoId` = "bundle:" + 묶음 id)
@Model
final class TodoBundleItem {
    @Attribute(.unique) var id: String
    var plannerId: String?
    /// 묶음이 속한 날 (0시)
    var day: Date
    /// 사용자가 쓴 이름. nil이면 「첫 할 일 외 N개」 (할 일이 빠지면 같이 바뀜)
    var customTitle: String?
    /// 묶음 카테고리 (타임블록 색·리포트 집중 시간). nil = 미분류
    var categoryId: String?
    /// 묶은 할 일 id (보여 줄 순서대로 — 순서 바꾸기로 바뀜)
    var todoIds: [String] = []
    /// 투두 탭 고정 (할 일 고정과 같은 구역)
    var isPinned: Bool = false
    /// 투두 탭 목록 자리. 할 일 순서(`Todo.listSortKey`)와 같은 척도. nil이면 첫 할 일 자리
    var sortOrder: Double? = nil
    var createdAt: Date

    init(
        id: String = UUID().uuidString,
        plannerId: String?,
        day: Date,
        customTitle: String?,
        categoryId: String?,
        todoIds: [String]
    ) {
        self.id = id
        self.plannerId = plannerId
        self.day = day
        self.customTitle = customTitle
        self.categoryId = categoryId
        self.todoIds = todoIds
        self.createdAt = .now
    }
}
