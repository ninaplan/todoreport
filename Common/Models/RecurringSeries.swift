import SwiftData
import Foundation

/// 반복 규칙의 유일한 진실 공급원. 로컬 전용 — Notion에 올리지 않는다.
@Model
final class RecurringSeries {
    @Attribute(.unique) var id: String
    var plannerId: String?
    var title: String
    var memo: String?
    var categoryId: String?
    var scheduledTime: Date?
    var alarmOffset: Int?
    var ruleData: Data
    var originDate: Date
    var endDate: Date?
    var occurrenceLimit: Int?
    var isActive: Bool
    /// 이 날짜까지 생성 여부를 검사했다. 삭제된 발생분을 다시 만들지 않기 위해 사용.
    var lastMaterializedThrough: Date?
    var createdAt: Date
    /// 「루틴으로 기록」 스위치. nil = 사용자가 안 고름 → 반복 규칙으로 기본값(`isRoutine` 참고). 로컬 전용
    var routineFlag: Bool? = nil
    /// 반복 주기를 「이후 모두」로 바꿔 새로 생긴 반복이면, 바로 앞 반복 id. 루틴 리포트가 한 줄로 이어 세는 데 쓴다. 로컬 전용
    var previousSeriesId: String? = nil

    init(
        id: String = UUID().uuidString,
        plannerId: String? = nil,
        title: String,
        memo: String? = nil,
        categoryId: String? = nil,
        scheduledTime: Date? = nil,
        alarmOffset: Int? = nil,
        ruleData: Data,
        originDate: Date,
        endDate: Date? = nil,
        occurrenceLimit: Int? = nil,
        isActive: Bool = true,
        lastMaterializedThrough: Date? = nil
    ) {
        self.id = id
        self.plannerId = plannerId
        self.title = title
        self.memo = memo
        self.categoryId = categoryId
        self.scheduledTime = scheduledTime
        self.alarmOffset = alarmOffset
        self.ruleData = ruleData
        self.originDate = originDate
        self.endDate = endDate
        self.occurrenceLimit = occurrenceLimit
        self.isActive = isActive
        self.lastMaterializedThrough = lastMaterializedThrough
        self.createdAt = .now
    }
}
