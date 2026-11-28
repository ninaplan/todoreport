import Foundation
import Observation

/// 월간 리포트 맨 위 다짐 카드 상태 (플래너·달마다 새로 만든다)
@Observable
final class MonthlyPledgeViewModel {
    let plannerId: String?
    let year: Int
    let month: Int
    let isCurrentMonth: Bool
    let isReadOnly: Bool

    private(set) var pledge: String?
    private(set) var isEditing = false
    var draft = ""

    private let service = MonthlyPledgeService.shared

    init(plannerId: String?, year: Int, month: Int, isCurrentMonth: Bool, isReadOnly: Bool) {
        self.plannerId = plannerId
        self.year = year
        self.month = month
        self.isCurrentMonth = isCurrentMonth
        self.isReadOnly = isReadOnly
        self.pledge = service.pledgeText(plannerId: plannerId, year: year, month: month)
    }

    /// 이번 달인데 다짐이 없으면 처음부터 입력 칸을 보여 준다
    var showsInlineInput: Bool {
        !isReadOnly && (isEditing || (pledge == nil && isCurrentMonth))
    }

    var isOverLimit: Bool { draft.count > MonthlyPledgeService.maxLength }

    func beginEditing() {
        guard !isReadOnly else { return }
        draft = pledge ?? ""
        isEditing = true
    }

    /// 리턴·저장 버튼·포커스가 빠질 때 (입력 중 다른 곳 탭 = 저장, 앱 공통 규칙)
    func commit() {
        guard !isReadOnly else { return }
        let wasEditing = isEditing
        isEditing = false
        let trimmed = draft.trimmingCharacters(in: .whitespacesAndNewlines)
        // 처음 입력 칸(다짐 없음)에서 아무것도 안 쓰고 나간 건 저장할 게 없음
        guard wasEditing || !trimmed.isEmpty else { return }
        service.save(draft, plannerId: plannerId, year: year, month: month)
        pledge = service.pledgeText(plannerId: plannerId, year: year, month: month)
        draft = ""
    }
}
