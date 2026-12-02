import Foundation

/// 할 일이 투두 탭·수집함 등 다른 곳에서 바뀌면(`todosDidChange`) 그 할 일의 블록 알림을 다시 맞춘다.
/// 예전엔 타임블록 화면에서 바꿀 때만 맞춰서, 투두 탭에서 미룬 할 일의 블록 알림이 원래 시각에 울렸음
@MainActor
final class TimeBlockAlarmRefresher {
    static let shared = TimeBlockAlarmRefresher()

    private var observer: NSObjectProtocol?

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
                TimeBlockService.shared.resyncAlarms(todoIds: ids)
            }
        }
        TimeBlockService.shared.resyncAllUpcomingAlarms()
    }

    /// 다시 앞으로 올 때 (노션에서 받아온 변경 등)
    func refreshAll() {
        TimeBlockService.shared.resyncAllUpcomingAlarms()
    }
}
