import Foundation
import SwiftData

/// 노션에서 지운 할 일을 앱에서도 지운다.
/// - 노션 목록에 안 보인다는 이유만으로는 지우지 않는다 (권한·일시 오류로 할 일이 통째로 사라지는 것을 막으려고 v1.0.7부터 그렇게 함)
/// - 대신 목록에 없는 할 일의 페이지를 노션에 직접 물어보고(`/api/notion/todo/status`) **휴지통에 있음**이 확인된 것만 지운다.
///   「찾을 수 없음」(권한 문제일 수 있음)·오류는 그대로 둔다
/// - 앱에서 막 고쳤거나 노션에 보낼 기록이 남은 할 일은 묻지 않는다 (앱 변경이 아직 안 올라갔을 수 있음)
@MainActor
final class NotionDeletionCheck {
    static let shared = NotionDeletionCheck()
    private init() {}

    private var context: ModelContext { PersistenceController.shared.context }

    /// 「노션에 있음」으로 확인한 페이지 → 확인한 시각 (같은 페이지를 자주 묻지 않게)
    private var confirmedActiveAt: [String: Date] = [:]
    private static let activeRecheckInterval: TimeInterval = 10 * 60
    private static let recentLocalChangeInterval: TimeInterval = 60
    private static let maxPagesPerCheck = 50

    /// 날짜 pull 뒤: 그날 할 일 중 노션 목록에 없던 것을 확인
    func reconcile(day: Date, plannerId: String?, seenPageIds: Set<String>, token: String?) async {
        let start = Calendar.current.startOfDay(for: day)
        guard let end = Calendar.current.date(byAdding: .day, value: 1, to: start) else { return }
        let distantPast = Date.distantPast
        let descriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate {
                $0.notionPageId != "" && ($0.date ?? distantPast) >= start && ($0.date ?? distantPast) < end
            }
        )
        await reconcile(descriptor: descriptor, plannerId: plannerId, seenPageIds: seenPageIds, token: token)
    }

    /// 수집함 pull 뒤: 날짜 없는 할 일 중 노션 목록에 없던 것을 확인
    func reconcileInbox(plannerId: String?, seenPageIds: Set<String>, token: String?) async {
        let descriptor = FetchDescriptor<TodoItem>(
            predicate: #Predicate { $0.notionPageId != "" && $0.date == nil }
        )
        await reconcile(descriptor: descriptor, plannerId: plannerId, seenPageIds: seenPageIds, token: token)
    }

    // MARK: - Private

    private func reconcile(
        descriptor: FetchDescriptor<TodoItem>,
        plannerId: String?,
        seenPageIds: Set<String>,
        token: String?
    ) async {
        guard let plannerId else { return }
        let now = Date.now
        let candidates = ((try? context.fetch(descriptor)) ?? []).filter { item in
            guard item.plannerId == plannerId, !seenPageIds.contains(item.notionPageId) else { return false }
            if let modified = item.localModifiedAt, now.timeIntervalSince(modified) < Self.recentLocalChangeInterval {
                return false
            }
            if let checked = confirmedActiveAt[item.notionPageId],
               now.timeIntervalSince(checked) < Self.activeRecheckInterval {
                return false
            }
            return !hasQueuedOperation(localId: item.id, notionPageId: item.notionPageId)
        }
        guard !candidates.isEmpty else { return }

        let pageIds = Array(candidates.map(\.notionPageId).prefix(Self.maxPagesPerCheck))
        let statuses: [String: String]
        do {
            let response: StatusResponse = try await APIClient.shared.post(
                "/api/notion/todo/status",
                body: StatusRequest(pageIds: pageIds),
                token: token
            )
            statuses = response.statuses
        } catch {
            AppLogger.shared.warn("NotionDeletionCheck", "페이지 상태 확인 실패 - \(error.localizedDescription)")
            return
        }

        var deletedIds: [String] = []
        for item in candidates {
            // 확인하는 사이 앱에서 지웠으면 건너뜀
            guard !item.isDeleted else { continue }
            switch statuses[item.notionPageId] {
            case "trashed":
                // 확인 사이에 앱에서 고쳤으면 건너뜀
                if let modified = item.localModifiedAt, modified > now { continue }
                deletedIds.append(item.id)
                SyncQueueManager.shared.clearPendingTodoOperations(notionPageId: item.notionPageId, localId: item.id)
                TodoNotificationManager.shared.cancel(for: item.id)
                context.delete(item)
            case "active":
                confirmedActiveAt[item.notionPageId] = now
            default:
                continue
            }
        }
        guard !deletedIds.isEmpty else { return }
        try? context.save()
        TodoChangeNotice.post(todoIds: deletedIds)
        AppLogger.shared.info("NotionDeletionCheck", "노션 휴지통 확인 → 앱에서 \(deletedIds.count)개 삭제")
    }

    /// 노션에 보낼 기록(만들기·고치기·지우기)이 남아 있으면 앱 쪽 변경이 아직 안 올라간 것
    private func hasQueuedOperation(localId: String, notionPageId: String) -> Bool {
        let descriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> { item in
                (item.entityId == localId || item.entityId == notionPageId) &&
                (item.status == "pending" || item.status == "processing")
            }
        )
        return (try? context.fetch(descriptor))?.isEmpty == false
    }

    private struct StatusRequest: Encodable {
        let pageIds: [String]
    }

    private struct StatusResponse: Decodable {
        let statuses: [String: String]
    }
}
