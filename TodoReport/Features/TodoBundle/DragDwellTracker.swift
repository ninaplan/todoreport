import Foundation
import Observation

/// 끌던 것을 다른 것 위에 잠깐(0.5초) 올려 두면 「묶기 준비」 — iOS 홈 화면 폴더처럼.
/// 지나가기만 하면 묶이지 않는다 (투두 탭 줄·타임블록 블록 공통)
@MainActor
@Observable
final class DragDwellTracker {
    /// 머문 시간이 지나 놓으면 묶이는 대상 id
    private(set) var armedTargetId: String?
    @ObservationIgnored private var hoverTargetId: String?
    @ObservationIgnored private var task: Task<Void, Never>?
    /// 묶기 준비가 되는 순간 (진동 등)
    @ObservationIgnored var onArmed: (() -> Void)?

    static let dwell: Duration = .milliseconds(500)

    /// 지금 손가락 아래 대상 (nil = 묶을 대상 위가 아님). 같은 대상이면 시간을 이어서 잰다
    func hover(_ targetId: String?) {
        guard targetId != hoverTargetId else { return }
        hoverTargetId = targetId
        armedTargetId = nil
        task?.cancel()
        guard let targetId else { return }
        task = Task { @MainActor [weak self] in
            try? await Task.sleep(for: Self.dwell)
            guard let self, !Task.isCancelled, self.hoverTargetId == targetId else { return }
            self.armedTargetId = targetId
            self.onArmed?()
        }
    }

    func reset() {
        task?.cancel()
        task = nil
        hoverTargetId = nil
        armedTargetId = nil
    }
}
