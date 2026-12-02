import Foundation
import Observation

/// 「지금 재는 중」 상태를 화면들이 함께 보는 곳 (타임블록 탭, 나중에 잠금 화면·위젯).
/// 쓰기는 `FocusSessionService`를 거친다. 멈춤은 데이터로는 구간이 끝난 것과 같아서
/// 「멈춤」 표시만 따로 기억한다 (마지막으로 멈춘 블록 하나, UserDefaults).
@Observable
final class FocusTracker {
    static let shared = FocusTracker()

    private let service = FocusSessionService.shared
    private static let pausedBlockKey = "focusPausedBlockId"

    /// 지금 재는 중인 구간
    private(set) var running: FocusSession?
    /// 멈춤 상태로 보여 줄 블록 (▶로 이어서 잴 수 있음)
    private(set) var pausedBlockId: String?
    /// 측정 기록이 바뀔 때마다 1씩 커진다 → 화면이 기록을 다시 읽는 신호
    private(set) var changeToken = 0

    private init() {
        pausedBlockId = UserDefaults.standard.string(forKey: Self.pausedBlockKey)
        running = service.runningSession()
    }

    // MARK: - 상태

    func isRunning(blockId: String) -> Bool {
        running?.blockId == blockId
    }

    func isPaused(blockId: String) -> Bool {
        pausedBlockId == blockId && !isRunning(blockId: blockId)
    }

    /// 저장소에서 다시 읽는다. 재는 중 블록이 지워졌으면 측정을 끝낸다 (블록 삭제·할 일 삭제 등 모든 경로)
    func refresh() {
        var current = service.runningSession()
        if let session = current, !service.blockExists(id: session.blockId) {
            _ = try? service.endRunning()
            current = nil
            changeToken += 1
        }
        running = current
        if let paused = pausedBlockId, !service.blockExists(id: paused) {
            setPaused(nil)
        }
    }

    // MARK: - 동작

    /// ▶ — 블록 측정 시작 (멈춘 블록이면 이어서). 다른 블록을 재던 중이면 그 블록은 멈춤으로
    func start(blockId: String, todoId: String, plannerId: String?, day: Date) throws {
        let previous = running
        running = try service.start(blockId: blockId, todoId: todoId, plannerId: plannerId, day: day)
        if let previous, previous.blockId != blockId {
            setPaused(previous.blockId)
        } else if pausedBlockId == blockId {
            setPaused(nil)
        }
        changeToken += 1
    }

    /// ⏸ — 재는 중인 측정을 멈춘다
    func pause() throws {
        guard let current = running else { return }
        try service.endRunning()
        running = nil
        setPaused(current.blockId)
        changeToken += 1
    }

    /// ■ 측정만 끝내기 · ✓ 완료 — 이 블록의 측정을 끝내고 멈춤 표시도 지운다
    func finish(blockId: String) throws {
        if running?.blockId == blockId {
            try service.endRunning()
            running = nil
            changeToken += 1
        }
        if pausedBlockId == blockId {
            setPaused(nil)
        }
    }

    /// 멈춤 표시만 지운다 (완료했거나 지난 날 블록일 때)
    func clearPaused() {
        setPaused(nil)
    }

    /// 측정 기록을 손으로 고친 뒤 (재는 중 구간의 시작이 바뀌었을 수 있음)
    func recordsDidChange() {
        running = service.runningSession()
        changeToken += 1
    }

    // MARK: - Private

    private func setPaused(_ blockId: String?) {
        pausedBlockId = blockId
        if let blockId {
            UserDefaults.standard.set(blockId, forKey: Self.pausedBlockKey)
        } else {
            UserDefaults.standard.removeObject(forKey: Self.pausedBlockKey)
        }
    }
}
