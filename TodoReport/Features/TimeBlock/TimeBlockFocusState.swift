import Foundation

/// 블록 카드·팝업에 보여 줄 집중 측정 상태 (`FocusTracker` + 그날 측정 기록에서 ViewModel이 만든다).
struct TimeBlockFocusState: Equatable {
    enum Phase: Equatable {
        /// 재고 있지 않음 (잰 기록이 있을 수도 있음)
        case idle
        /// 재는 중. `since` = 지금 구간을 시작한 시각
        case running(since: Date)
        /// 멈춤 (▶로 이어서)
        case paused
    }

    var phase: Phase
    /// 끝난 구간 합(초). 재는 중인 구간은 빼고 센다 (흐르는 시간은 화면이 `since`부터 센다)
    var finishedSeconds: TimeInterval
    /// ▶를 보여 줄지 (오늘 블록만)
    var canStart: Bool

    static let none = TimeBlockFocusState(phase: .idle, finishedSeconds: 0, canStart: false)

    var isRunning: Bool {
        if case .running = phase { return true }
        return false
    }

    var isPaused: Bool { phase == .paused }

    /// 잰 적이 있거나 재는 중
    var hasRecord: Bool { finishedSeconds > 0 || isRunning }

    /// 카드에 ▶/⏸ 버튼을 둘지
    var showsButton: Bool { canStart || isRunning || isPaused }

    /// 흐르는 시간 표시의 기준 시각 = 지금 구간 시작 - 이미 잰 시간
    var timerReferenceDate: Date? {
        guard case .running(let since) = phase else { return nil }
        return since.addingTimeInterval(-finishedSeconds)
    }

    /// 지금까지 잰 시간(초)
    func totalSeconds(now: Date) -> TimeInterval {
        guard case .running(let since) = phase else { return finishedSeconds }
        return finishedSeconds + max(now.timeIntervalSince(since), 0)
    }

    /// 멈춤 등 고정 표시용 「17:12」 / 「1:05:12」
    static func clockText(seconds: TimeInterval) -> String {
        let total = max(Int(seconds), 0)
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }
}
