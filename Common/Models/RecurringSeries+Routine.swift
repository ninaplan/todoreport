import Foundation

extension RecurrenceRule {
    /// 「루틴으로 기록」 기본값. 매일·평일·주말·매주·격주 = 루틴, 매월·매년 = 일정에 가까워 아님
    var isRoutineByDefault: Bool {
        switch self {
        case .daily, .weekdays, .weekends, .weekly, .biweekly: return true
        case .monthly, .yearly: return false
        }
    }
}

extension RecurringSeries {
    /// 리포트 루틴 카드에 넣을지. 사용자가 스위치를 안 건드렸으면 규칙으로 정한다
    /// (따로 마이그레이션 없이 기존 반복 할 일에도 기본값이 적용됨)
    var isRoutine: Bool {
        routineFlag ?? (decodedRule?.isRoutineByDefault ?? false)
    }
}
