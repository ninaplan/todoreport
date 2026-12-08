import Foundation
import SwiftData

@MainActor
final class SyncQueueManager {
    static let shared = SyncQueueManager()
    private init() {
        clearUnprocessableQueueItems()
        // 실패 기록은 앱을 켤 때 지우지 않는다 (노션 연결이 끊긴 동안의 변경을 다시 연결 후 보내려고).
        // 7일 지나면 `clearOldItems`가 지운다
        clearOldItems()
        recoverStuckProcessingItems()
    }

    private var context: ModelContext { PersistenceController.shared.context }
    private var isProcessingPaused = false

    func pauseProcessing() {
        isProcessingPaused = true
        print("[SyncQueue] ⏸️ 처리 일시정지")
    }

    func resumeProcessing() {
        isProcessingPaused = false
        print("[SyncQueue] ▶️ 처리 일시정지 해제")
    }

    private var hasNotionConnectedPlanner: Bool {
        PlannerService.shared.store.contains { $0.isNotionConnected }
    }

    // MARK: - Enqueue

    func enqueueTodoCreate(_ todo: Todo) {
        guard let payload = encodedTodoCreatePayload(todo) else { return }
        print("[SyncQueue] ➕ enqueue create - \(todo.title)")
        enqueue(action: "create", entityType: "todo", entityId: todo.id,
                payload: payload, plannerId: todo.plannerId)
    }

    /// 인박스(날짜 없음) 전용 생성. 기존 create/encodedTodoBaseBody와 분리.
    func enqueueInboxTodoCreate(_ todo: Todo) {
        guard let payload = encodedInboxTodoCreatePayload(todo) else { return }
        print("[SyncQueue] 📥 enqueue createInbox - \(todo.title)")
        enqueue(action: "createInbox", entityType: "todo", entityId: todo.id,
                payload: payload, plannerId: todo.plannerId)
    }

    func enqueueTodoUpdate(_ todo: Todo) {
        guard !todo.notionPageId.isEmpty else {
            let lid = todo.id

            // 1) pending/processing create·createInbox가 있으면 페이로드를 최신 상태로 갱신
            //    "processing" 포함: create가 전송 중일 때도 payload를 최신으로 유지
            let pendingCreateDesc = FetchDescriptor<SyncQueueItem>(
                predicate: #Predicate<SyncQueueItem> { item in
                    item.entityId == lid &&
                    (item.action == "create" || item.action == "createInbox") &&
                    (item.status == "pending" || item.status == "processing")
                }
            )
            if let existing = try? context.fetch(pendingCreateDesc).first {
                guard isPlannerNotionConnected(todo.plannerId) else {
                    context.delete(existing)
                    try? context.save()
                    print("[SyncQueue] 🗑️ pending \(existing.action) 삭제 - Notion 미연결 plannerId:\(todo.plannerId ?? "nil")")
                    return
                }
                let payload: Data?
                if existing.action == "createInbox" {
                    payload = encodedInboxTodoCreatePayload(todo)
                } else {
                    payload = encodedTodoCreatePayload(todo)
                }
                guard let payload else { return }
                existing.payload = payload
                existing.createdAt = .now
                try? context.save()
                print("[SyncQueue] 🔄 pending \(existing.action) 페이로드 갱신 - \(lid) status:\(existing.status)")
                return
            }

            // 2) create가 완료됐다면 SwiftData에 notionPageId가 세팅돼 있을 수 있음
            let todoItemDesc = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == lid })
            if let current = try? context.fetch(todoItemDesc).first,
               !current.notionPageId.isEmpty {
                guard let payload = encodedTodoUpdatePayload(todo) else { return }
                enqueue(action: "update", entityType: "todo", entityId: current.notionPageId,
                        payload: payload, plannerId: todo.plannerId)
                print("[SyncQueue] ➕ update enqueue (resolved) - \(lid) → \(current.notionPageId)")
                return
            }

            // 3) notionPageId 미확정 → localId로 enqueue, 처리 시점에 Processor가 해소
            guard let payload = encodedTodoUpdatePayload(todo) else { return }
            enqueue(action: "update", entityType: "todo", entityId: lid,
                    payload: payload, plannerId: todo.plannerId)
            print("[SyncQueue] ➕ update enqueue (localId 임시) - \(lid)")
            return
        }
        guard let payload = encodedTodoUpdatePayload(todo) else { return }
        enqueue(action: "update", entityType: "todo", entityId: todo.notionPageId,
                payload: payload, plannerId: todo.plannerId)
        print("[SyncQueue] ➕ update enqueue (notionPageId) - \(todo.notionPageId)")
    }

    /// 데일리 리포트 relation 전용 연결 (일반 update와 분리 — 완료 체크 등이 relation을 덮어쓰지 않음)
    func enqueueTodoRelationLink(_ todo: Todo) {
        guard !todo.notionRelationLinked else {
            print("[SyncQueue] 🚫 relation link 스킵 - 이미 연결됨 \(todo.notionPageId)")
            return
        }
        guard let payload = encodedTodoRelationLinkPayload(todo) else { return }

        let entityId: String
        if !todo.notionPageId.isEmpty {
            entityId = todo.notionPageId
        } else {
            let lid = todo.id
            let todoItemDesc = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.id == lid })
            if let current = try? context.fetch(todoItemDesc).first,
               !current.notionPageId.isEmpty {
                entityId = current.notionPageId
            } else {
                entityId = lid
            }
        }

        print("[SyncQueue] 🔗 enqueue relation link - \(entityId)")
        enqueue(action: "update", entityType: "todo", entityId: entityId,
                payload: payload, plannerId: todo.plannerId)
    }

    func enqueueTodoDelete(notionPageId: String, plannerId: String?) {
        guard !notionPageId.isEmpty else {
            print("[SyncQueue] 🚫 delete 스킵 - notionPageId 없음")
            return
        }
        enqueue(action: "delete", entityType: "todo", entityId: notionPageId,
                payload: Data(), plannerId: plannerId)
    }

    // MARK: - Notion 연결 완료 시 호출

    func onNotionConnected() {
        print("[SyncQueue] 🔔 onNotionConnected 호출")
        processIfConnected()
    }

    // MARK: - Private

    func isPlannerNotionConnected(_ plannerId: String?) -> Bool {
        guard let plannerId else { return false }
        guard let planner = PlannerService.shared.store.first(where: { $0.id == plannerId }) else {
            return false
        }
        return planner.isNotionConnected
    }

    private func enqueue(action: String, entityType: String, entityId: String, payload: Data, plannerId: String?) {
        guard isPlannerNotionConnected(plannerId) else {
            #if DEBUG
            debugLogEnqueueSkip(action: action, entityType: entityType, entityId: entityId, plannerId: plannerId)
            #else
            print("[SyncQueue] 🚫 enqueue 스킵 - Notion 미연결 plannerId:\(plannerId ?? "nil")")
            #endif
            return
        }

        // update 중복 방지: 동일 entityId의 pending update 항목이 있으면 payload를 최신으로 교체
        if action == "update" {
            let eid = entityId
            let descriptor = FetchDescriptor<SyncQueueItem>(
                predicate: #Predicate<SyncQueueItem> { item in
                    item.entityId == eid &&
                    item.action == "update" &&
                    item.status == "pending"
                }
            )
            if let existing = try? context.fetch(descriptor).first {
                guard isPlannerNotionConnected(existing.plannerId) else {
                    context.delete(existing)
                    try? context.save()
                    print("[SyncQueue] 🗑️ pending update 삭제 - Notion 미연결 plannerId:\(existing.plannerId ?? "nil")")
                    return
                }
                existing.payload = mergeUpdatePayload(existing: existing.payload, incoming: payload) ?? payload
                existing.createdAt = .now
                try? context.save()
                processIfConnected()
                return
            }
        }

        let item = SyncQueueItem(
            action: action,
            entityType: entityType,
            entityId: entityId,
            payload: payload,
            plannerId: plannerId
        )
        context.insert(item)
        try? context.save()
        processIfConnected()
    }

    func hasPendingCreate(for localId: String) -> Bool {
        let descriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> { item in
                item.entityId == localId &&
                (item.action == "create" || item.action == "createInbox") &&
                (item.status == "pending" || item.status == "processing")
            }
        )
        return (try? context.fetch(descriptor))?.isEmpty == false
    }

    func hasPendingUpdate(for entityId: String) -> Bool {
        let descriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> { item in
                item.entityId == entityId &&
                item.action == "update" &&
                (item.status == "pending" || item.status == "processing")
            }
        )
        return (try? context.fetch(descriptor))?.isEmpty == false
    }

    func hasPendingDelete(for entityId: String) -> Bool {
        let descriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> { item in
                item.entityId == entityId &&
                item.action == "delete" &&
                (item.status == "pending" || item.status == "processing")
            }
        )
        return (try? context.fetch(descriptor))?.isEmpty == false
    }

    func hasPendingOperation(for pageId: String) -> Bool {
        hasPendingCreate(for: pageId) || hasPendingUpdate(for: pageId) || hasPendingDelete(for: pageId)
    }

    var hasPendingItems: Bool {
        let descriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> { $0.status == "pending" || $0.status == "processing" }
        )
        return (try? context.fetch(descriptor))?.isEmpty == false
    }

    var pendingQueueCounts: (pending: Int, processing: Int, failed: Int) {
        let descriptor = FetchDescriptor<SyncQueueItem>()
        guard let items = try? context.fetch(descriptor) else {
            return (0, 0, 0)
        }
        var pending = 0
        var processing = 0
        var failed = 0
        for item in items {
            switch item.status {
            case "pending": pending += 1
            case "processing": processing += 1
            case "failed": failed += 1
            default: break
            }
        }
        return (pending, processing, failed)
    }

    /// Notion 페이지가 삭제된 경우(404) — 해당 todo의 pending/processing 큐 항목 전부 제거
    func clearPendingTodoOperations(notionPageId: String, localId: String?) {
        let descriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> {
                $0.entityType == "todo" &&
                ($0.status == "pending" || $0.status == "processing")
            }
        )
        guard let items = try? context.fetch(descriptor), !items.isEmpty else { return }
        let targetIds = Set([notionPageId, localId].compactMap { $0 })
        let toDelete = items.filter { targetIds.contains($0.entityId) }
        guard !toDelete.isEmpty else { return }
        toDelete.forEach { context.delete($0) }
        try? context.save()
        print("[SyncQueue] 🗑️ Notion 404 → 큐 \(toDelete.count)개 제거 notionPageId:\(notionPageId)")
    }

    func processIfConnected() {
        guard !isProcessingPaused else {
            print("[SyncQueue] ⏸️ 일시정지 중 - 스킵")
            return
        }
        guard hasNotionConnectedPlanner else {
            print("[SyncQueue] ⚠️ Notion 연결된 플래너 없음 - 스킵")
            return
        }
        print("[SyncQueue] ▶️ 처리 시작")
        Task { await SyncQueueProcessor.shared.process() }
    }

    // MARK: - 다시 연결 후 (`NotionConnectionHealth`)

    /// 노션 다시 연결·열쇠 새로 받기 뒤: 밀린 변경을 노션에 다시 보낸다.
    /// - 실패 기록(failed) → 처음부터 다시 시도 (삭제도 여기로 돌아옴)
    /// - 노션 페이지가 없는 할 일 → 만들기 (이미 만들기 기록이 있으면 건너뜀 — 중복 방지)
    /// - 마지막으로 노션에 올라간 뒤 앱에서 고친 할 일(최근 30일) → 업데이트.
    ///   노션 수정 시각은 분 단위라 1분 여유를 둔다
    func recoverAfterReconnect(plannerIds: [String]) {
        let ids = Set(plannerIds)
        guard !ids.isEmpty else { return }

        let failedDesc = FetchDescriptor<SyncQueueItem>(predicate: #Predicate<SyncQueueItem> { $0.status == "failed" })
        var revived = 0
        for item in (try? context.fetch(failedDesc)) ?? [] {
            guard let plannerId = item.plannerId, ids.contains(plannerId) else { continue }
            item.status = "pending"
            item.retryCount = 0
            item.requeueCount = 0
            revived += 1
        }
        try? context.save()

        let cutoff = Calendar.current.date(byAdding: .day, value: -30, to: .now) ?? .distantPast
        var created = 0
        var updated = 0
        for plannerId in ids {
            let pid: String? = plannerId
            let todoDesc = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.plannerId == pid })
            for item in (try? context.fetch(todoDesc)) ?? [] {
                if item.notionPageId.isEmpty {
                    guard !hasAnyCreate(for: item.id) else { continue }
                    let todo = item.toTodo()
                    if todo.date == nil {
                        enqueueInboxTodoCreate(todo)
                    } else {
                        enqueueTodoCreate(todo)
                    }
                    created += 1
                } else if let modified = item.localModifiedAt, modified > cutoff,
                          modified > (item.notionLastEditedTime ?? .distantPast).addingTimeInterval(60) {
                    enqueueTodoUpdate(item.toTodo())
                    updated += 1
                }
            }
        }
        AppLogger.shared.info("SyncQueue", "다시 연결 후 다시 보내기 - 실패 기록 \(revived)개, 만들기 \(created)개, 업데이트 \(updated)개")
        processIfConnected()
    }

    /// 만들기 기록이 상태와 상관없이 있는지 (다시 보내기 중복 방지)
    private func hasAnyCreate(for localId: String) -> Bool {
        let descriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> { item in
                item.entityId == localId && (item.action == "create" || item.action == "createInbox")
            }
        )
        return (try? context.fetch(descriptor))?.isEmpty == false
    }

    // MARK: - Cleanup

    /// Notion 미연동·플래너 없음 pending/processing 항목 정리 (기존 orphan queue 포함)
    private func clearUnprocessableQueueItems() {
        let descriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> {
                $0.status == "pending" || $0.status == "processing"
            }
        )
        guard let items = try? context.fetch(descriptor), !items.isEmpty else { return }
        let toDelete = items.filter { !isPlannerNotionConnected($0.plannerId) }
        guard !toDelete.isEmpty else { return }
        toDelete.forEach { context.delete($0) }
        try? context.save()
        print("[SyncQueue] 🗑️ 처리 불가 항목 \(toDelete.count)개 삭제 (미연동 플래너)")
    }

    private func clearOldItems() {
        let cutoff = Calendar.current.date(byAdding: .day, value: -7, to: .now) ?? .now
        let descriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> { $0.createdAt < cutoff }
        )
        guard let items = try? context.fetch(descriptor), !items.isEmpty else { return }
        items.forEach { context.delete($0) }
        try? context.save()
        print("[SyncQueue] 🗑️ 오래된 항목 \(items.count)개 삭제 (7일 초과)")
    }

    private func recoverStuckProcessingItems() {
        let descriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> { $0.status == "processing" }
        )
        guard let items = try? context.fetch(descriptor), !items.isEmpty else { return }
        items.forEach { $0.status = "pending" }
        try? context.save()
        print("[SyncQueue] 🔧 processing 고아 항목 \(items.count)개 → pending 복구")
    }

    // MARK: - Todo Payload

    private struct TodoPayloadContext {
        let planner: Planner
        let mapping: TodoPropsMapping
        let reportMapping: ReportPropsMapping
        let legacyTodo: TodoPropsMapping?
        let legacyReport: ReportPropsMapping?
        let legacyTodoDBId: String?
        let legacyReportDBId: String?

        init?(todo: Todo) {
            guard let planner = PlannerService.shared.store.first(where: { $0.id == todo.plannerId }) else {
                print("[SyncQueue] ❌ payload: planner not found - todoId:\(todo.id) plannerId:\(todo.plannerId ?? "nil")")
                return nil
            }
            self.planner = planner
            self.mapping = planner.decodedTodoPropsMapping
            self.reportMapping = planner.decodedReportPropsMapping

            let prefix = "kr.nock.TodoReport."
            let pid = planner.id
            let defaults = UserDefaults.standard
            func legacyString(_ key: String) -> String? {
                defaults.string(forKey: "\(prefix)\(pid).\(key)") ?? defaults.string(forKey: "\(prefix)\(key)")
            }
            func legacyMapping<T: Decodable>(_ key: String, as type: T.Type) -> T? {
                let data = defaults.data(forKey: "\(prefix)\(pid).\(key)") ?? defaults.data(forKey: "\(prefix)\(key)")
                return data.flatMap { try? JSONDecoder().decode(type, from: $0) }
            }
            self.legacyTodo = legacyMapping("todoPropsMapping", as: TodoPropsMapping.self)
            self.legacyReport = legacyMapping("reportPropsMapping", as: ReportPropsMapping.self)
            self.legacyTodoDBId = legacyString("todoDBId")
            self.legacyReportDBId = legacyString("reportDBId")
        }
    }

    private func encodedTodoCreatePayload(_ todo: Todo) -> Data? {
        // 신규 생성은 date 필수. 날짜 없는 생성은 encodedInboxTodoCreatePayload 사용.
        guard let body = encodedTodoBaseBody(todo: todo, includeReportFields: true, allowNilDate: false) else { return nil }
        print("[Payload:create] plannerId:\(todo.plannerId ?? "nil") date:\(body["date"] ?? "")")
        return try? JSONSerialization.data(withJSONObject: body)
    }

    /// 인박스 POST `/api/notion/todo/inbox`용. date·리포트 relation 필드 없음.
    private func encodedInboxTodoCreatePayload(_ todo: Todo) -> Data? {
        guard let ctx = TodoPayloadContext(todo: todo) else { return nil }
        let planner = ctx.planner
        let mapping = ctx.mapping

        var body: [String: Any] = [
            "title": todo.title,
            "isCompleted": todo.isCompleted,
            "isPinned": todo.isPinned,
        ]
        body["plannerId"] = ctx.planner.id
        if let memo = todo.memo { body["memo"] = memo }
        if let v = planner.notionTodoDBId ?? ctx.legacyTodoDBId { body["dbId"] = v }
        if let v = mapping.completed ?? ctx.legacyTodo?.completed { body["completedProp"] = v }
        if let v = mapping.memo ?? ctx.legacyTodo?.memo { body["memoProp"] = v }
        if let v = mapping.isPinned ?? ctx.legacyTodo?.isPinned { body["isPinnedProp"] = v }
        CategoryNotionSync.shared.appendToPayload(&body, todo: todo, planner: planner)
        print("[Payload:createInbox] plannerId:\(ctx.planner.id)")
        return try? JSONSerialization.data(withJSONObject: body)
    }

    private func encodedTodoUpdatePayload(_ todo: Todo) -> Data? {
        // 기존 항목 수정: date == nil → JSON null(날짜 제거). 신규 생성과 분리.
        guard let body = encodedTodoBaseBody(todo: todo, includeReportFields: false, allowNilDate: true) else { return nil }
        print("[Payload:update] plannerId:\(todo.plannerId ?? "nil") date:\(body["date"] ?? "")")
        return try? JSONSerialization.data(withJSONObject: body)
    }

    private func encodedTodoRelationLinkPayload(_ todo: Todo) -> Data? {
        guard let ctx = TodoPayloadContext(todo: todo) else { return nil }
        guard let date = todo.date else { return nil }
        var body: [String: Any] = [
            "linkDailyReport": true,
            "date": seoulDateString(from: date),
        ]
        body["plannerId"] = ctx.planner.id
        if let st = todo.scheduledTime {
            let fmt = ISO8601DateFormatter()
            fmt.formatOptions = [.withInternetDateTime, .withColonSeparatorInTimeZone]
            fmt.timeZone = TimeZone(identifier: "Asia/Seoul")
            body["scheduledTime"] = fmt.string(from: st)
        }
        if let v = ctx.planner.notionTodoDBId ?? ctx.legacyTodoDBId { body["dbId"] = v }
        if let v = ctx.planner.notionReportDBId ?? ctx.legacyReportDBId { body["reportDBId"] = v }
        if let v = ctx.mapping.reportRelation ?? ctx.legacyTodo?.reportRelation { body["reportRelationProp"] = v }
        if let v = ctx.reportMapping.date ?? ctx.legacyReport?.date { body["reportDateProp"] = v }
        print("[Payload:relation] plannerId:\(ctx.planner.id) date:\(body["date"] ?? "")")
        return try? JSONSerialization.data(withJSONObject: body)
    }

    /// - Parameter allowNilDate: true면 `todo.date == nil`을 JSON null로 직렬화(날짜 제거). false면 date 필수(생성 경로).
    private func encodedTodoBaseBody(todo: Todo, includeReportFields: Bool, allowNilDate: Bool) -> [String: Any]? {
        guard let ctx = TodoPayloadContext(todo: todo) else { return nil }

        let datePayload: Any
        if let date = todo.date {
            datePayload = seoulDateString(from: date)
        } else if allowNilDate {
            datePayload = NSNull()
        } else {
            return nil
        }

        let planner = ctx.planner
        let mapping = ctx.mapping

        var body: [String: Any] = [
            "title": todo.title,
            "date": datePayload,
            "isCompleted": todo.isCompleted,
            "isPinned": todo.isPinned,
        ]
        body["plannerId"] = ctx.planner.id
        // 날짜 없을 때 scheduledTime만 보내는 건 의미 없음 → date가 있을 때만 포함
        if todo.date != nil, let st = todo.scheduledTime {
            let fmt = ISO8601DateFormatter()
            fmt.formatOptions = [.withInternetDateTime, .withColonSeparatorInTimeZone]
            fmt.timeZone = TimeZone(identifier: "Asia/Seoul")
            body["scheduledTime"] = fmt.string(from: st)
        }
        // alarmOffset은 로컬 전용(SwiftData + 알림). 노션 속성 매핑 없음 → payload에 넣지 않음
        if let memo = todo.memo { body["memo"] = memo }
        if let v = planner.notionTodoDBId ?? ctx.legacyTodoDBId { body["dbId"] = v }
        if let v = mapping.completed ?? ctx.legacyTodo?.completed { body["completedProp"] = v }
        if let v = mapping.date ?? ctx.legacyTodo?.date { body["dateProp"] = v }
        if let v = mapping.memo ?? ctx.legacyTodo?.memo { body["memoProp"] = v }
        if let v = mapping.isPinned ?? ctx.legacyTodo?.isPinned { body["isPinnedProp"] = v }
        if includeReportFields {
            if let v = planner.notionReportDBId ?? ctx.legacyReportDBId { body["reportDBId"] = v }
            if let v = mapping.reportRelation ?? ctx.legacyTodo?.reportRelation { body["reportRelationProp"] = v }
            if let v = ctx.reportMapping.date ?? ctx.legacyReport?.date { body["reportDateProp"] = v }
        }
        CategoryNotionSync.shared.appendToPayload(&body, todo: todo, planner: planner)
        return body
    }

    private static let reportPayloadKeys: Set<String> = [
        "linkDailyReport", "reportDBId", "reportRelationProp", "reportDateProp"
    ]

    private func mergeUpdatePayload(existing: Data, incoming: Data) -> Data? {
        guard var merged = decodePayloadDict(existing),
              let incomingDict = decodePayloadDict(incoming) else { return nil }

        let incomingWantsLink = incomingDict["linkDailyReport"] as? Bool == true
        let existingWantsLink = merged["linkDailyReport"] as? Bool == true

        for (key, value) in incomingDict where !Self.reportPayloadKeys.contains(key) {
            merged[key] = value
        }

        if incomingWantsLink {
            for key in Self.reportPayloadKeys {
                if let value = incomingDict[key] { merged[key] = value }
            }
        } else if !existingWantsLink {
            for key in Self.reportPayloadKeys { merged.removeValue(forKey: key) }
        }

        return try? JSONSerialization.data(withJSONObject: merged)
    }

    private func decodePayloadDict(_ data: Data) -> [String: Any]? {
        try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    private func seoulDateString(from date: Date) -> String {
        let fmt = DateFormatter()
        fmt.dateFormat = "yyyy-MM-dd"
        fmt.timeZone = TimeZone(identifier: "Asia/Seoul")
        return fmt.string(from: date)
    }

    #if DEBUG
    func debugDumpQueueItems() {
        let dateFormatter = ISO8601DateFormatter()
        print("[SyncQueue:Dump] ========== 큐 상세 로그 ==========")

        let pendingDescriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> { $0.status == "pending" },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        let pendingItems = (try? context.fetch(pendingDescriptor)) ?? []
        print("[SyncQueue:Dump] --- pending (\(pendingItems.count)개) ---")

        var plannerCounts: [String: Int] = [:]
        for item in pendingItems {
            let key = item.plannerId ?? "nil"
            plannerCounts[key, default: 0] += 1
        }
        print("[SyncQueue:Dump] plannerId별 개수:")
        for (plannerId, count) in plannerCounts.sorted(by: { $0.key < $1.key }) {
            let resolvedPlannerId = plannerId == "nil" ? nil : plannerId
            let connected = isPlannerNotionConnected(resolvedPlannerId)
            print("[SyncQueue:Dump]   \(plannerId): \(count)개, isPlannerNotionConnected: \(connected)")
        }

        var actionCounts: [String: Int] = [:]
        for item in pendingItems {
            actionCounts[item.action, default: 0] += 1
        }
        print("[SyncQueue:Dump] action별 개수: create=\(actionCounts["create", default: 0]), update=\(actionCounts["update", default: 0]), delete=\(actionCounts["delete", default: 0])")

        let retryGte1Count = pendingItems.filter { $0.retryCount >= 1 }.count
        let requeueGte1Count = pendingItems.filter { $0.requeueCount >= 1 }.count
        print("[SyncQueue:Dump] retryCount >= 1: \(retryGte1Count)개, requeueCount >= 1: \(requeueGte1Count)개")

        print("[SyncQueue:Dump] 가장 오래된 pending 5개:")
        for item in pendingItems.prefix(5) {
            print("[SyncQueue:Dump]   entityId:\(item.entityId) action:\(item.action) plannerId:\(item.plannerId ?? "nil") retryCount:\(item.retryCount) requeueCount:\(item.requeueCount) createdAt:\(dateFormatter.string(from: item.createdAt))")
        }

        let processingDescriptor = FetchDescriptor<SyncQueueItem>(
            predicate: #Predicate<SyncQueueItem> { $0.status == "processing" },
            sortBy: [SortDescriptor(\.createdAt)]
        )
        let processingItems = (try? context.fetch(processingDescriptor)) ?? []
        print("[SyncQueue:Dump] --- processing (\(processingItems.count)개) ---")

        let stuckThreshold = Date().addingTimeInterval(-10 * 60)
        for item in processingItems {
            let stuckMark = item.createdAt < stuckThreshold ? " ⚠️ 오래 갇힘" : ""
            print("[SyncQueue:Dump]   entityId:\(item.entityId) action:\(item.action) plannerId:\(item.plannerId ?? "nil") createdAt:\(dateFormatter.string(from: item.createdAt))\(stuckMark)")
        }

        print("[SyncQueue:Dump] ====================================")
    }

    private func debugLogEnqueueSkip(action: String, entityType: String, entityId: String, plannerId: String?) {
        let reason: String
        if plannerId == nil {
            reason = "plannerId nil"
        } else if PlannerService.shared.store.first(where: { $0.id == plannerId }) == nil {
            reason = "planner not found in store (plannerId: \(plannerId ?? "nil"))"
        } else {
            reason = "planner exists but isNotionConnected == false (plannerId: \(plannerId ?? "nil"))"
        }
        print("[SyncQueue] 🚫 enqueue 스킵 - \(action) \(entityType) entityId:\(entityId) reason:\(reason)")
    }
    #endif
}
