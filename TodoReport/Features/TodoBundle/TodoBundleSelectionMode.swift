import Foundation

/// 투두 탭에서 할 일을 고르는 모드
enum TodoBundleSelectionMode: Equatable {
    /// ⋯ 「할 일 묶기」 — 2개 이상 골라 새 묶음
    case create
    /// 묶음 줄 「할 일 추가」 — 고른 할 일을 이 묶음에
    case add(bundleId: String)
}

/// 묶음 이름 입력 창
enum TodoBundleNamePrompt: Equatable {
    /// 새로 묶기 (고른 할 일 id, 고른 순서)
    case create(todoIds: [String])
    /// 이름 바꾸기
    case rename(bundleId: String)
}
