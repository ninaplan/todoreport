import Foundation

enum FocusSessionError: Error, Equatable {
    case saveFailed
    /// 다른 측정 기록과 시간이 겹침 (한 번에 하나만 재므로)
    case overlap
    /// 끝이 시작보다 1분 이상 늦지 않음
    case tooShort
    /// 아직 오지 않은 시각
    case future
}
