import Foundation
import SwiftData
import Observation

// MARK: - Planner 모델

struct Planner: Identifiable, Hashable, Codable {
    let id: String
    var name: String
    var colorHex: String
    var isNotionConnected: Bool
    var notionTodoDBId: String?
    var notionReportDBId: String?
    var notionCategoryDBId: String?  // v2 Pro: 카테고리 전용 DB
    // 플래너별 Notion 토큰 (nil이면 NotionAuthManager Keychain 토큰 fallback)
    var notionAccessToken: String?
    var notionRefreshToken: String?
    var notionWorkspaceConnectionId: String?
    // 아이콘: SF Symbol 이름 또는 "photo"
    var iconType: String?
    var iconImageData: Data?
    var createdAt: Date
    // Notion 속성 매핑 (JSON 문자열로 저장)
    var todoPropsMapping: String?
    var reportPropsMapping: String?
    // Pro 해지 후 읽기 전용 전환 여부
    var isReadOnly: Bool
    var sortOrder: Double
    /// 「별점」 대신 보일 이름 (nil = 기본). `PlannerService.setRatingLabel`로만 바꾼다 (`update(from:)`에서 덮어쓰지 않음)
    var ratingLabel: String? = nil
    /// 별점 아이콘·색 (nil = 기본). `PlannerService.setRatingStyle`로만 바꾼다 (`update(from:)`에서 덮어쓰지 않음)
    var ratingIcon: String? = nil
    var ratingColorHex: String? = nil

    init(
        id: String = UUID().uuidString,
        name: String,
        colorHex: String = "#FD6845",
        isNotionConnected: Bool = false,
        notionTodoDBId: String? = nil,
        notionReportDBId: String? = nil,
        notionCategoryDBId: String? = nil,
        notionAccessToken: String? = nil,
        notionRefreshToken: String? = nil,
        notionWorkspaceConnectionId: String? = nil,
        iconType: String? = nil,
        iconImageData: Data? = nil,
        createdAt: Date = .now,
        todoPropsMapping: String? = nil,
        reportPropsMapping: String? = nil,
        isReadOnly: Bool = false,
        sortOrder: Double = 0
    ) {
        self.id = id
        self.name = name
        self.colorHex = colorHex
        self.isNotionConnected = isNotionConnected
        self.notionTodoDBId = notionTodoDBId
        self.notionReportDBId = notionReportDBId
        self.notionCategoryDBId = notionCategoryDBId
        self.notionAccessToken = notionAccessToken
        self.notionRefreshToken = notionRefreshToken
        self.notionWorkspaceConnectionId = notionWorkspaceConnectionId
        self.iconType = iconType
        self.iconImageData = iconImageData
        self.createdAt = createdAt
        self.todoPropsMapping = todoPropsMapping
        self.reportPropsMapping = reportPropsMapping
        self.isReadOnly = isReadOnly
        self.sortOrder = sortOrder
    }

    // 이 플래너에서 사용할 Notion 액세스 토큰
    // 워크스페이스 연결 참조 → 레거시 플래너별 토큰 → Keychain fallback
    var resolvedNotionToken: String? {
        if let connectionId = notionWorkspaceConnectionId,
           let connection = PlannerService.shared.notionWorkspaceConnection(id: connectionId) {
            return connection.accessToken
        }
        return notionAccessToken ?? NotionAuthManager.shared.accessToken
    }

    var resolvedNotionRefreshToken: String? {
        if let connectionId = notionWorkspaceConnectionId,
           let connection = PlannerService.shared.notionWorkspaceConnection(id: connectionId) {
            return connection.refreshToken
        }
        return notionRefreshToken
    }

    var decodedTodoPropsMapping: TodoPropsMapping {
        guard let json = todoPropsMapping,
              let data = json.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(TodoPropsMapping.self, from: data) else {
            return TodoPropsMapping()
        }
        return decoded
    }

    var decodedReportPropsMapping: ReportPropsMapping {
        guard let json = reportPropsMapping,
              let data = json.data(using: .utf8),
              let decoded = try? JSONDecoder().decode(ReportPropsMapping.self, from: data) else {
            return ReportPropsMapping()
        }
        return decoded
    }

    var deleteConfirmationMessage: String {
        if isNotionConnected {
            return String(localized: "노션에 저장된 데이터는 그대로 있어요. 앱에서 연결만 완전히 제거하며, 다시 사용하려면 재연동이 필요해요.")
        }
        return String(localized: "로컬에만 저장된 데이터라 삭제하면 복구할 수 없어요.")
    }
}

// MARK: - PlannerService

@Observable
final class PlannerService {
    static let shared = PlannerService()

    private init() {
        setup()
    }

    private(set) var store: [Planner] = []
    private(set) var selectedPlannerId: String = ""

    var selectedPlanner: Planner? {
        store.first(where: { $0.id == selectedPlannerId }) ?? store.first
    }

    /// 읽기 전용이 아닌 플래너 수 (다운그레이드 필요 여부 판단용)
    var activePlannerCount: Int {
        store.filter { !$0.isReadOnly }.count
    }

    private var context: ModelContext { PersistenceController.shared.context }

    // MARK: - 디폴트 이름 생성

    static let defaultNamePool: [String] = [
        String(localized: "내 플래너"),
        String(localized: "나의 할 일"),
        String(localized: "오늘의 투두"),
        String(localized: "일상 기록"),
        String(localized: "할 일 모음"),
        String(localized: "나만의 계획")
    ]

    func generateDefaultName() -> String {
        let existing = Set(store.map { $0.name })
        let candidates = Self.defaultNamePool.filter { !existing.contains($0) }
        return candidates.randomElement() ?? String(localized: "내 플래너 \(store.count + 1)")
    }

    // MARK: - Setup (앱 최초 실행 시 기본 플래너 생성 + 기존 데이터 backfill)

    private func setup() {
        refreshStore()

        if store.isEmpty {
            let item = PlannerItem.from(Planner(name: generateDefaultName()))
            context.insert(item)
            try? context.save()
            refreshStore()
        }

        migrateGlobalNotionContextIfNeeded()
        migrateCategoryColorSetDefaultIfNeeded()
        AppGroupUserDefaults.syncTodoHideCompletedFromStandard()
        if let savedId = AppGroupUserDefaults.selectedPlannerId(),
           store.contains(where: { $0.id == savedId }) {
            selectedPlannerId = savedId
        } else {
            selectedPlannerId = store.first?.id ?? ""
            if !selectedPlannerId.isEmpty {
                AppGroupUserDefaults.setSelectedPlannerId(selectedPlannerId)
            }
        }
        backfillPlannerId(selectedPlannerId)
    }

    // MARK: - 레거시 마이그레이션 (한 번만 실행)

    private func migrateGlobalNotionContextIfNeeded() {
        let flag = "notionContextMigrated"
        guard !UserDefaults.standard.bool(forKey: flag) else { return }
        defer { UserDefaults.standard.set(true, forKey: flag) }

        let allItems = (try? context.fetch(FetchDescriptor<PlannerItem>())) ?? []
        guard let connectedItem = allItems.first(where: { $0.isNotionConnected }) else {
            return
        }

        let pid = connectedItem.id
        let prefix = "kr.nock.TodoReport."
        let scopedPrefix = "\(prefix)\(pid)."
        let defaults = UserDefaults.standard

        if connectedItem.notionAccessToken == nil {
            connectedItem.notionAccessToken = NotionAuthManager.shared.readLegacyAccessToken()
        }
        if connectedItem.notionTodoDBId == nil {
            connectedItem.notionTodoDBId = defaults.string(forKey: "\(scopedPrefix)todoDBId")
                ?? defaults.string(forKey: "\(prefix)todoDBId")
        }
        if connectedItem.notionReportDBId == nil {
            connectedItem.notionReportDBId = defaults.string(forKey: "\(scopedPrefix)reportDBId")
                ?? defaults.string(forKey: "\(prefix)reportDBId")
        }
        if connectedItem.todoPropsMapping == nil {
            if let data = defaults.data(forKey: "\(scopedPrefix)todoPropsMapping")
                ?? defaults.data(forKey: "\(prefix)todoPropsMapping"),
               let json = String(data: data, encoding: .utf8) {
                connectedItem.todoPropsMapping = json
            }
        }
        if connectedItem.reportPropsMapping == nil {
            if let data = defaults.data(forKey: "\(scopedPrefix)reportPropsMapping")
                ?? defaults.data(forKey: "\(prefix)reportPropsMapping"),
               let json = String(data: data, encoding: .utf8) {
                connectedItem.reportPropsMapping = json
            }
        }

        try? context.save()
        refreshStore()
        print("[Migration] ✅ 노션 컨텍스트 마이그레이션 완료 - plannerId:\(pid)")
    }

    private func refreshStore() {
        let descriptor = FetchDescriptor<PlannerItem>(sortBy: [
            SortDescriptor(\.sortOrder),
            SortDescriptor(\.createdAt)
        ])
        store = (try? context.fetch(descriptor))?.map { $0.toPlanner() } ?? []
    }

    /// store 변경 후 SwiftData 최신 상태 반영 (설정 저장 직후 등)
    func reloadFromStore() {
        refreshStore()
    }

    // MARK: - Notion Workspace Connection

    func notionWorkspaceConnection(id: String) -> NotionWorkspaceConnection? {
        let descriptor = FetchDescriptor<NotionWorkspaceConnection>(
            predicate: #Predicate { $0.id == id }
        )
        return try? context.fetch(descriptor).first
    }

    @discardableResult
    func upsertNotionWorkspaceConnection(
        workspaceId: String,
        workspaceName: String,
        accessToken: String,
        refreshToken: String?,
        botId: String?
    ) throws -> String {
        let descriptor = FetchDescriptor<NotionWorkspaceConnection>(
            predicate: #Predicate { $0.workspaceId == workspaceId }
        )
        let now = Date.now
        if let existing = try context.fetch(descriptor).first {
            existing.accessToken = accessToken
            existing.refreshToken = refreshToken
            existing.workspaceName = workspaceName
            existing.botId = botId
            existing.updatedAt = now
            try context.save()
            return existing.id
        }

        let connection = NotionWorkspaceConnection(
            workspaceId: workspaceId,
            workspaceName: workspaceName,
            accessToken: accessToken,
            refreshToken: refreshToken,
            botId: botId,
            createdAt: now,
            updatedAt: now
        )
        context.insert(connection)
        try context.save()
        return connection.id
    }

    // MARK: - 카테고리 색 세트 (플래너별, 예전 팔레트 세트 칸 `categoryPaletteSetId`를 다시 씀)

    func categoryColorSetId(plannerId: String?) -> String {
        guard let plannerId else { return CategoryColorSet.defaultId }
        let descriptor = FetchDescriptor<PlannerItem>(predicate: #Predicate { $0.id == plannerId })
        return CategoryColorSet.normalizedId((try? context.fetch(descriptor).first)?.categoryPaletteSetId)
    }

    /// 세트 고르기가 생기기 전(앱 기본 = 「기본」) 플래너를 한 번 앱 기본(노션)으로. 사용자가 고른 적이 없으므로 안전
    private func migrateCategoryColorSetDefaultIfNeeded() {
        let key = "categoryColorSetDefaultMigratedV1"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let items = (try? context.fetch(FetchDescriptor<PlannerItem>())) ?? []
        for item in items where item.categoryPaletteSetId == CategoryColorSet.basicId
            || !CategoryColorSet.all.contains(where: { $0.id == item.categoryPaletteSetId }) {
            item.categoryPaletteSetId = CategoryColorSet.defaultId
        }
        do {
            try context.save()
            UserDefaults.standard.set(true, forKey: key)
        } catch {
            return
        }
    }

    func setCategoryColorSetId(_ setId: String, plannerId: String?) {
        guard let plannerId else { return }
        let descriptor = FetchDescriptor<PlannerItem>(predicate: #Predicate { $0.id == plannerId })
        guard let item = try? context.fetch(descriptor).first, item.categoryPaletteSetId != setId else { return }
        item.categoryPaletteSetId = setId
        try? context.save()
    }

    // MARK: - 별점 이름 (플래너별, 「별점」 대신 보일 이름)

    /// 앞뒤 공백을 지우고 최대 글자 수로 자른다. 비면 nil(기본 「별점」)
    func setRatingLabel(_ label: String?, plannerId: String) {
        let normalized = RatingLabel.normalized(label)
        let descriptor = FetchDescriptor<PlannerItem>(predicate: #Predicate { $0.id == plannerId })
        guard let item = try? context.fetch(descriptor).first, item.ratingLabel != normalized else { return }
        item.ratingLabel = normalized
        try? context.save()
        refreshStore()
    }

    // MARK: - 별점 아이콘·색 (플래너별)

    /// 아이콘이 nil(기본 ⭐)이면 색도 지운다
    func setRatingStyle(icon: String?, colorHex: String?, plannerId: String) {
        let newColor = icon == nil ? nil : colorHex
        let descriptor = FetchDescriptor<PlannerItem>(predicate: #Predicate { $0.id == plannerId })
        guard let item = try? context.fetch(descriptor).first,
              item.ratingIcon != icon || item.ratingColorHex != newColor else { return }
        item.ratingIcon = icon
        item.ratingColorHex = newColor
        try? context.save()
        refreshStore()
    }

    func otherPlannersSharing(connectionId: String, excluding plannerId: String) -> Int {
        store.filter {
            $0.id != plannerId && $0.notionWorkspaceConnectionId == connectionId
        }.count
    }

    func deleteNotionWorkspaceConnection(id: String) {
        let descriptor = FetchDescriptor<NotionWorkspaceConnection>(
            predicate: #Predicate { $0.id == id }
        )
        guard let connection = try? context.fetch(descriptor).first else { return }
        context.delete(connection)
        try? context.save()
    }

    /// 계정 삭제 후 온보딩 재진입용 — store 비우기·기본 로컬 플래너 1개 생성
    func resetStoreAfterAccountDeletion() {
        selectedPlannerId = ""
        refreshStore()
        guard store.isEmpty else {
            if let first = store.first {
                selectPlanner(first)
            }
            return
        }
        let planner = Planner(name: generateDefaultName())
        context.insert(PlannerItem.from(planner))
        try? context.save()
        refreshStore()
        if let first = store.first {
            selectPlanner(first)
        }
    }

    // 기존 데이터(plannerId가 nil 또는 빈 문자열)를 기본 플래너 ID로 설정
    private func backfillPlannerId(_ defaultId: String) {
        guard !defaultId.isEmpty else { return }
        var changed = false

        if let items = try? context.fetch(FetchDescriptor<TodoItem>()) {
            for item in items where item.plannerId == nil || item.plannerId == "" {
                item.plannerId = defaultId
                changed = true
            }
        }
        if let items = try? context.fetch(FetchDescriptor<DailyReportItem>()) {
            for item in items where item.plannerId == nil || item.plannerId == "" {
                item.plannerId = defaultId
                changed = true
            }
        }
        if let items = try? context.fetch(FetchDescriptor<CategoryItem>()) {
            for item in items where item.plannerId == nil || item.plannerId == "" {
                item.plannerId = defaultId
                changed = true
            }
        }

        if changed { try? context.save() }
    }

    // MARK: - CRUD

    func selectPlanner(_ planner: Planner) {
        selectedPlannerId = planner.id
        AppGroupUserDefaults.setSelectedPlannerId(planner.id)
    }

    func savePlanner(_ planner: Planner) async throws {
        let id = planner.id
        let descriptor = FetchDescriptor<PlannerItem>(predicate: #Predicate { $0.id == id })
        if let existing = try context.fetch(descriptor).first {
            existing.update(from: planner)
        } else {
            context.insert(PlannerItem.from(planner))
        }
        try context.save()
        refreshStore()
    }

    func reorderPlanners(_ newOrder: [Planner]) {
        let orderById = Dictionary(uniqueKeysWithValues: newOrder.enumerated().map { ($1.id, Double($0)) })
        guard let items = try? context.fetch(FetchDescriptor<PlannerItem>()) else { return }
        for item in items {
            if let order = orderById[item.id] {
                item.sortOrder = order
            }
        }
        try? context.save()
        refreshStore()
    }

    func resetNotionConnection(for planner: Planner) async {
        let id = planner.id
        let wasNotionConnected = planner.isNotionConnected
        let shouldClearGlobalSession = wasNotionConnected
            && countOtherNotionConnectedPlanners(excluding: id) == 0

        await revokeNotionTokenForPlannerDisconnect(planner)

        let todoDesc = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.plannerId == id })
        for item in (try? context.fetch(todoDesc)) ?? [] {
            item.notionPageId = ""
            item.notionRelationLinked = false
            item.notionLastEditedTime = nil
            item.notionCreatedAt = nil
        }

        let reportDesc = FetchDescriptor<DailyReportItem>(predicate: #Predicate { $0.plannerId == id })
        for item in (try? context.fetch(reportDesc)) ?? [] {
            item.notionPageId = ""
        }

        let queueDesc = FetchDescriptor<SyncQueueItem>(predicate: #Predicate { $0.plannerId == id })
        for item in (try? context.fetch(queueDesc)) ?? [] { context.delete(item) }

        let plannerDesc = FetchDescriptor<PlannerItem>(predicate: #Predicate { $0.id == id })
        if let item = try? context.fetch(plannerDesc).first {
            item.isNotionConnected  = false
            item.notionAccessToken  = nil
            item.notionRefreshToken = nil
            item.notionWorkspaceConnectionId = nil
            item.notionTodoDBId     = nil
            item.notionReportDBId   = nil
            item.todoPropsMapping   = nil
            item.reportPropsMapping = nil
        }

        try? context.save()
        refreshStore()

        if shouldClearGlobalSession {
            clearNotionGlobalSession()
        }

        print("[PlannerService] 🔄 노션 연결 해제 완료 - plannerId:\(id)")
    }

    // MARK: - Pro 해지 다운그레이드

    func downgradeToFree(keepPlannerId: String) {
        guard let items = try? context.fetch(FetchDescriptor<PlannerItem>()) else { return }
        for item in items {
            item.isReadOnly = (item.id != keepPlannerId)
        }
        try? context.save()
        refreshStore()
        if selectedPlannerId != keepPlannerId {
            selectedPlannerId = keepPlannerId
            AppGroupUserDefaults.setSelectedPlannerId(keepPlannerId)
        }
    }

    func restoreAllPlanners() {
        guard let items = try? context.fetch(FetchDescriptor<PlannerItem>()) else { return }
        for item in items {
            item.isReadOnly = false
        }
        try? context.save()
        refreshStore()
    }

    func deletePlanner(_ planner: Planner) async throws {
        guard store.count > 1 else { return }
        let id = planner.id
        let wasNotionConnected = planner.isNotionConnected
        let shouldClearGlobalSession = wasNotionConnected
            && countOtherNotionConnectedPlanners(excluding: id) == 0

        await revokeNotionTokenForPlannerDisconnect(planner)

        let todoDesc = FetchDescriptor<TodoItem>(predicate: #Predicate { $0.plannerId == id })
        for item in (try? context.fetch(todoDesc)) ?? [] { context.delete(item) }

        let reportDesc = FetchDescriptor<DailyReportItem>(predicate: #Predicate { $0.plannerId == id })
        for item in (try? context.fetch(reportDesc)) ?? [] { context.delete(item) }

        let categoryDesc = FetchDescriptor<CategoryItem>(predicate: #Predicate { $0.plannerId == id })
        for item in (try? context.fetch(categoryDesc)) ?? [] { context.delete(item) }

        let seriesDesc = FetchDescriptor<RecurringSeries>(predicate: #Predicate { $0.plannerId == id })
        let seriesItems = (try? context.fetch(seriesDesc)) ?? []
        RecurringSeriesBackupStore.shared.remove(seriesIds: seriesItems.map(\.id))
        for item in seriesItems { context.delete(item) }

        let timeBlockDesc = FetchDescriptor<TimeBlockItem>(predicate: #Predicate { $0.plannerId == id })
        let timeBlocks = (try? context.fetch(timeBlockDesc)) ?? []
        TimeBlockNotificationManager.shared.cancel(blockIds: timeBlocks.map(\.id))
        for item in timeBlocks { context.delete(item) }

        let focusDesc = FetchDescriptor<FocusSessionItem>(predicate: #Predicate { $0.plannerId == id })
        for item in (try? context.fetch(focusDesc)) ?? [] { context.delete(item) }

        let queueDesc = FetchDescriptor<SyncQueueItem>(predicate: #Predicate { $0.plannerId == id })
        for item in (try? context.fetch(queueDesc)) ?? [] { context.delete(item) }

        let pledgeDesc = FetchDescriptor<MonthlyPledgeItem>(predicate: #Predicate { $0.plannerId == id })
        for item in (try? context.fetch(pledgeDesc)) ?? [] { context.delete(item) }

        let snapshotDesc = FetchDescriptor<MonthlyInsightSnapshot>(predicate: #Predicate { $0.plannerId == id })
        for item in (try? context.fetch(snapshotDesc)) ?? [] { context.delete(item) }

        PostponeStatsService.shared.deleteAll(plannerId: id)

        let plannerDesc = FetchDescriptor<PlannerItem>(predicate: #Predicate { $0.id == id })
        guard let plannerItem = try context.fetch(plannerDesc).first else { return }
        context.delete(plannerItem)

        try context.save()
        refreshStore()
        TodoViewModel.removePersistedCategoryFilter(plannerId: id)
        PostponeStatsSetting.shared.remove(plannerId: id)
        if selectedPlannerId == planner.id {
            selectedPlannerId = store.first?.id ?? ""
        }

        if shouldClearGlobalSession {
            clearNotionGlobalSession()
        }
    }

    // MARK: - Notion 세션 정리

    private func countOtherNotionConnectedPlanners(excluding plannerId: String) -> Int {
        store.filter { $0.id != plannerId && $0.isNotionConnected }.count
    }

    private func revokeNotionTokenForPlannerDisconnect(_ planner: Planner) async {
        if let connectionId = planner.notionWorkspaceConnectionId {
            if otherPlannersSharing(connectionId: connectionId, excluding: planner.id) > 0 {
                return
            }
            let token = notionWorkspaceConnection(id: connectionId)?.accessToken
            await revokePlannerNotionTokenBestEffort(token)
            deleteNotionWorkspaceConnection(id: connectionId)
        } else {
            await revokePlannerNotionTokenBestEffort(planner.notionAccessToken)
        }
    }

    private func revokePlannerNotionTokenBestEffort(_ token: String?) async {
        guard let token, !token.isEmpty else { return }
        do {
            try await APIClient.shared.revokeNotionToken(token)
        } catch {
            AppLogger.shared.error(
                "PlannerService",
                "Notion 토큰 revoke 실패 (계속 진행): \(error.localizedDescription)"
            )
        }
    }

    @MainActor
    private func clearNotionGlobalSession() {
        NotionAuthManager.shared.signOut()
    }
}
