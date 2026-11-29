import Foundation
import Observation
import SwiftData

/// 반복 할 일 「루틴으로 기록」 스위치 저장.
/// 편집 화면에서 고른 값은 저장 버튼을 누를 때까지 `pendingFlag`로 들고 있다가
/// ① 이미 있는 반복이면 `commitPending(seriesId:)`로, ② 저장하면서 새 반복이 생기면 `applyPending(to:)`로 넣는다.
/// (반복을 만드는 길이 여러 곳이라 각 저장 경로를 고치지 않으려고 이렇게 둠)
@Observable
final class RoutineFlagService {
    static let shared = RoutineFlagService()
    private init() {}

    /// 이번 편집에서 사용자가 스위치를 직접 바꿨으면 그 값. nil = 안 건드림(기본값·기존 값 유지)
    private(set) var pendingFlag: Bool?

    private var context: ModelContext { PersistenceController.shared.context }

    /// 편집·추가 화면이 열릴 때
    func resetPending() {
        pendingFlag = nil
    }

    func setPending(_ isRoutine: Bool) {
        pendingFlag = isRoutine
    }

    /// 지금 저장된 반복의 루틴 여부 (반복이 없으면 nil)
    func isRoutine(seriesId: String) -> Bool? {
        fetchSeries(id: seriesId)?.isRoutine
    }

    /// 편집 화면 저장: 이미 있는 반복에 바로 반영
    func commitPending(seriesId: String?) {
        guard let pendingFlag, let seriesId, let series = fetchSeries(id: seriesId) else { return }
        guard series.routineFlag != pendingFlag else { return }
        series.routineFlag = pendingFlag
        save()
    }

    /// 새 반복을 만들 때 (RecurringTodoManager가 부름). 넣은 뒤 비움
    func applyPending(to series: RecurringSeries) {
        guard let pendingFlag else { return }
        series.routineFlag = pendingFlag
        self.pendingFlag = nil
    }

    private func fetchSeries(id: String) -> RecurringSeries? {
        var descriptor = FetchDescriptor<RecurringSeries>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }

    private func save() {
        do {
            try context.save()
            RecurringSeriesBackupStore.shared.backupAll()
        } catch {
            AppLogger.shared.error("Routine", "루틴 스위치 저장 실패 \(error.localizedDescription)")
        }
    }
}
