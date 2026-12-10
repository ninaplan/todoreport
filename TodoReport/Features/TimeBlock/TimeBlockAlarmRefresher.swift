import Foundation

/// 할 일이 투두 탭·수집함 등 다른 곳에서 바뀌면(`todosDidChange`) 그 할 일의 블록 알림을 다시 맞추고,
/// 다른 날로 간 할 일의 블록을 정리한다.
/// 예전엔 타임블록 화면에서 바꿀 때만 맞춰서, 투두 탭에서 미룬 할 일의 블록 알림이 원래 시각에 울렸음
@MainActor
final class TimeBlockAlarmRefresher {
    static let shared = TimeBlockAlarmRefresher()

    private var observer: NSObjectProtocol?
    private var bundleObserver: NSObjectProtocol?
    private var bundleRestoreObserver: NSObjectProtocol?

    private init() {}

    /// 앱 켤 때 1회. 놓친 변경을 정리하려고 오늘 이후 블록 알림도 한 번 다시 맞춘다
    func start() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: .todosDidChange,
            object: nil,
            queue: .main
        ) { note in
            let ids = note.userInfo?[TodoChangeNotice.todoIdsKey] as? [String] ?? []
            Task { @MainActor in
                // 다른 날·수집함으로 간 할 일의 블록은 숨김(5분 뒤 삭제), 돌아왔으면 다시 보이게
                TimeBlockService.shared.reconcileMovedBlocks(todoIds: ids)
                TimeBlockService.shared.resyncAlarms(todoIds: ids)
            }
        }
        // 할 일 묶음이 풀리면 그 묶음 블록을 바로 정리 (같은 스레드에서 — 화면이 다시 읽기 전에 끝나야 함)
        bundleObserver = NotificationCenter.default.addObserver(
            forName: TodoBundleNotice.didDissolve,
            object: nil,
            queue: nil
        ) { note in
            guard let bundleId = note.userInfo?[TodoBundleNotice.bundleIdKey] as? String else { return }
            let remaining = note.userInfo?[TodoBundleNotice.remainingTodoIdKey] as? String
            MainActor.assumeIsolated {
                TimeBlockService.shared.handleBundleDissolved(bundleId: bundleId, remainingTodoId: remaining)
            }
        }
        // 풀렸던 묶음이 되돌리기로 살아나면 그 할 일 블록을 다시 묶음 블록으로
        bundleRestoreObserver = NotificationCenter.default.addObserver(
            forName: TodoBundleNotice.didRestore,
            object: nil,
            queue: nil
        ) { note in
            guard let bundleId = note.userInfo?[TodoBundleNotice.bundleIdKey] as? String,
                  let todoId = note.userInfo?[TodoBundleNotice.fromTodoIdKey] as? String,
                  let day = note.userInfo?[TodoBundleNotice.dayKey] as? Date else { return }
            MainActor.assumeIsolated {
                TimeBlockService.shared.handleBundleRestored(bundleId: bundleId, fromTodoId: todoId, day: day)
            }
        }
        // 앱을 새로 켜면 실행 취소 기회가 없으므로, 다른 날로 간 할 일의 블록은 바로 지운다
        TimeBlockService.shared.reconcileMovedBlocks(deleteUntrackedNow: true)
        TimeBlockService.shared.resyncAllUpcomingAlarms()
        observePlannerChange()
    }

    /// 플래너를 바꾸면 잠금화면 표시를 그 플래너 블록으로 다시 고른다 (표시는 지금 플래너 블록만)
    private func observePlannerChange() {
        withObservationTracking {
            _ = PlannerService.shared.selectedPlannerId
        } onChange: {
            Task { @MainActor in
                TimeBlockService.shared.resyncAllUpcomingAlarms()
                TimeBlockAlarmRefresher.shared.observePlannerChange()
            }
        }
    }

    /// 다시 앞으로 올 때 (노션에서 받아온 변경 등)
    func refreshAll() {
        TimeBlockService.shared.reconcileMovedBlocks()
        TimeBlockService.shared.resyncAllUpcomingAlarms()
    }
}
