import Foundation
import SwiftData
import Observation

enum CategoryNotionMode: String, Codable {
    case appOnly
    case select
    case database
}

enum CategoryNotionProperty {
    static let supportedTypes = ["select", "status"]

    static func candidates(from properties: [NotionProperty]) -> [NotionProperty] {
        properties.filter { supportedTypes.contains($0.type) }
    }
}

struct NotionCategoryOption: Identifiable, Equatable {
    let id: String
    let name: String
}

@Observable
@MainActor
final class CategoryNotionSync {
    static let shared = CategoryNotionSync()
    private init() {}

    private var context: ModelContext { PersistenceController.shared.context }
    @ObservationIgnored private var cachedNotionOptionsByPlannerId: [String: [NotionCategoryOption]] = [:]
    /// 앱에서 노션 옵션을 만들고 연결한 시각 (카테고리 id → 시각, 앱이 켜져 있는 동안만).
    /// 옵션을 만든 직후엔 백엔드 캐시·노션 반영이 늦어 옛 목록이 올 수 있어서,
    /// 이 시간 안에는 「노션에서 지워졌다」고 보지 않는다
    @ObservationIgnored private var recentlyLinkedAt: [String: Date] = [:]
    private static let recentLinkGracePeriod: TimeInterval = 5 * 60

    // MARK: - Mode

    func resolvedMode(for planner: Planner) -> CategoryNotionMode {
        if planner.notionCategoryDBId != nil { return .database }
        guard hasCategoryPropertyMapping(planner.decodedTodoPropsMapping) else { return .appOnly }
        let linkedToNotion = planner.isNotionConnected
            || (planner.notionTodoDBId != nil && planner.resolvedNotionToken != nil)
        return linkedToNotion ? .select : .appOnly
    }

    func isSelectSyncEnabled(for planner: Planner) -> Bool {
        resolvedMode(for: planner) == .select
    }

    // MARK: - Fetch Notion options

    func fetchNotionOptions(planner: Planner) async -> [NotionCategoryOption] {
        guard let dbId = planner.notionTodoDBId,
              let token = planner.resolvedNotionToken,
              hasCategoryPropertyMapping(planner.decodedTodoPropsMapping),
              let url = URL(string: "\(BackendBaseURL.resolved)/api/notion/databases/\(dbId)/properties") else {
            AppLogger.shared.warn("CategoryNotionSync", "노션 옵션 조회 스킵 - DB/토큰/속성명 없음")
            return []
        }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                AppLogger.shared.warn("CategoryNotionSync", "노션 옵션 조회 실패 - 응답 없음")
                return []
            }
            guard http.statusCode == 200 else {
                let body = String(data: data, encoding: .utf8) ?? ""
                AppLogger.shared.warn(
                    "CategoryNotionSync",
                    "노션 옵션 조회 실패 - HTTP \(http.statusCode): \(body.prefix(200))"
                )
                return []
            }
            let decoded = try JSONDecoder().decode(CategoryPropertiesResponse.self, from: data)
            guard let prop = resolveCategoryProperty(
                mapping: planner.decodedTodoPropsMapping,
                properties: decoded.properties
            ) else {
                let available = decoded.properties
                    .filter { CategoryNotionProperty.supportedTypes.contains($0.type) }
                    .map { "\($0.name)(\($0.type))" }
                    .joined(separator: ", ")
                AppLogger.shared.warn(
                    "CategoryNotionSync",
                    "카테고리 속성 매핑을 찾을 수 없음. 후보: [\(available)]"
                )
                return []
            }
            await reconcileCategoryPropertyMapping(for: planner, resolvedProperty: prop)
            await reconcileCategoryPropType(for: planner, resolvedType: prop.type)
            let options: [NotionCategoryOption]
            if let details = prop.selectOptions, !details.isEmpty {
                options = details.map { NotionCategoryOption(id: $0.id, name: $0.name) }
            } else {
                options = (prop.options ?? []).enumerated().map {
                    NotionCategoryOption(id: "name:\($0.element)", name: $0.element)
                }
            }
            cacheNotionOptions(plannerId: planner.id, options: options)
            return options
        } catch {
            AppLogger.shared.warn("CategoryNotionSync", "노션 옵션 조회 실패 - \(error.localizedDescription)")
            return []
        }
    }

    /// 매핑에 저장된 categoryPropType과 노션 실제 type이 다르면 매핑을 보정해 둠
    private func reconcileCategoryPropType(for planner: Planner, resolvedType: String) async {
        guard planner.decodedTodoPropsMapping.categoryPropType != resolvedType else { return }
        var updated = planner
        var mapping = updated.decodedTodoPropsMapping
        mapping.categoryPropType = resolvedType
        if let data = try? JSONEncoder().encode(mapping),
           let json = String(data: data, encoding: .utf8) {
            updated.todoPropsMapping = json
            try? await PlannerService.shared.savePlanner(updated)
        }
    }

    /// 속성명·property ID가 어긋난 매핑을 노션 DB 기준으로 보정
    private func reconcileCategoryPropertyMapping(
        for planner: Planner,
        resolvedProperty: CategoryPropertiesResponse.PropItem
    ) async {
        var mapping = planner.decodedTodoPropsMapping
        let needsUpdate = mapping.category != resolvedProperty.name
            || mapping.categoryPropId != resolvedProperty.id
        guard needsUpdate else { return }
        mapping.category = resolvedProperty.name
        mapping.categoryPropId = resolvedProperty.id
        var updated = planner
        if let data = try? JSONEncoder().encode(mapping),
           let json = String(data: data, encoding: .utf8) {
            updated.todoPropsMapping = json
            try? await PlannerService.shared.savePlanner(updated)
        }
    }

    private func hasCategoryPropertyMapping(_ mapping: TodoPropsMapping) -> Bool {
        mapping.category != nil || mapping.categoryPropId != nil
    }

    private func resolveCategoryProperty(
        mapping: TodoPropsMapping,
        properties: [CategoryPropertiesResponse.PropItem]
    ) -> CategoryPropertiesResponse.PropItem? {
        let typed = properties.filter { CategoryNotionProperty.supportedTypes.contains($0.type) }
        if let name = mapping.category,
           let prop = typed.first(where: { $0.name == name }) {
            return prop
        }
        if let propId = mapping.categoryPropId,
           let prop = typed.first(where: { $0.id == propId }) {
            return prop
        }
        return nil
    }

    // MARK: - 이름 일치 병합

    /// 이름 일치 병합 + 노션에만 있는 새 옵션을 앱 카테고리로 가져오기
    func syncCategoriesByName(plannerId: String) async {
        PlannerService.shared.reloadFromStore()
        guard let planner = PlannerService.shared.store.first(where: { $0.id == plannerId }),
              isSelectSyncEnabled(for: planner) else { return }

        let notionOptions = await fetchNotionOptions(planner: planner)

        guard !notionOptions.isEmpty else { return }

        let removedCount = await removeCategoriesDeletedInNotion(
            notionOptions: notionOptions,
            plannerId: plannerId
        )

        let all = (try? context.fetch(FetchDescriptor<CategoryItem>())) ?? []
        let plannerItems = all.filter { $0.plannerId == plannerId }

        let renamedCount = reconcileLinkedCategoryNames(
            notionOptions: notionOptions,
            plannerItems: plannerItems
        )
        let archivedNames = Set(
            plannerItems
                .filter { $0.statusRaw == CategoryStatus.archived.rawValue }
                .map { $0.name.trimmingCharacters(in: .whitespaces) }
        )
        let unlinked = plannerItems.filter {
            $0.statusRaw == CategoryStatus.active.rawValue && !$0.isLinkedToNotion
        }

        var usedOptionIds = Set(linkedOptionIds(plannerId: plannerId))
        var linkedCount = 0

        for item in unlinked {
            let normalizedName = item.name.trimmingCharacters(in: .whitespaces)
            guard !archivedNames.contains(normalizedName) else { continue }
            guard let option = notionOptions.first(where: { opt in
                let optionName = opt.name.trimmingCharacters(in: .whitespaces)
                return optionName == normalizedName &&
                !archivedNames.contains(optionName) &&
                !usedOptionIds.contains(opt.id)
            }) else { continue }

            item.notionOptionId = option.id
            item.notionOptionName = option.name
            usedOptionIds.insert(option.id)
            linkedCount += 1
        }

        let toImport = notionOptionsToImport(
            plannerItems: plannerItems,
            notionOptions: notionOptions,
            archivedNames: archivedNames,
            usedOptionIds: usedOptionIds
        )
        // archived 제외 — 보관 색까지 피하면 12색이 빨리 소진됨
        var usedColors = Set(
            plannerItems
                .filter { $0.status != .archived }
                .map(\.colorHex)
        )
        // 플래너가 고른 색 세트 안에서
        let colorSetId = PlannerService.shared.categoryColorSetId(plannerId: plannerId)
        for (offset, option) in toImport.enumerated() {
            let colorHex = Category.pickColor(used: usedColors, setId: colorSetId)
            usedColors.insert(colorHex)
            importNotionOnlyOption(
                option,
                plannerId: plannerId,
                plannerItems: plannerItems,
                sortOrder: plannerItems.count + offset,
                colorHex: colorHex
            )
            usedOptionIds.insert(option.id)
        }

        guard linkedCount > 0 || renamedCount > 0 || !toImport.isEmpty else {
            if removedCount > 0 { await CategoryService.shared.refresh() }
            return
        }
        try? context.save()
        await CategoryService.shared.refresh()
        AppLogger.shared.info(
            "CategoryNotionSync",
            "카테고리 동기화 - rename \(renamedCount)개, 병합 \(linkedCount)개, 노션 신규 \(toImport.count)개 planner=\(plannerId)"
        )
    }

    // MARK: - 노션에서 지운 옵션

    /// 노션 옵션에 연결돼 있었는데 노션에서 사라진 카테고리를 앱에서도 지운다.
    /// 남겨 두면 그 카테고리를 쓴 할 일이 올라갈 때 노션이 옵션을 다시 만들기 때문.
    /// 노션에 연결된 적 없는 카테고리와 보관한 카테고리는 건드리지 않는다.
    private func removeCategoriesDeletedInNotion(
        notionOptions: [NotionCategoryOption],
        plannerId: String
    ) async -> Int {
        let all = (try? context.fetch(FetchDescriptor<CategoryItem>())) ?? []
        let linked = all.filter {
            $0.plannerId == plannerId
                && $0.statusRaw == CategoryStatus.active.rawValue
                && $0.isLinkedToNotion
        }
        guard !linked.isEmpty else { return 0 }

        let optionIds = Set(notionOptions.map(\.id))
        let optionNames = Set(notionOptions.map { $0.name.trimmingCharacters(in: .whitespaces) })

        let now = Date()
        recentlyLinkedAt = recentlyLinkedAt.filter { now.timeIntervalSince($0.value) < Self.recentLinkGracePeriod }

        let missing = linked.filter { item in
            // 방금 만든·연결한 카테고리는 옛 목록 때문에 지우지 않게 건너뜀
            guard recentlyLinkedAt[item.id] == nil else { return false }
            if let optionId = item.notionOptionId, !optionId.hasPrefix("name:") {
                return !optionIds.contains(optionId)
            }
            let name = (item.notionOptionName ?? item.name).trimmingCharacters(in: .whitespaces)
            return !optionNames.contains(name)
        }
        guard !missing.isEmpty else { return 0 }

        // 연결된 게 여럿인데 전부 없으면 다른 DB·속성을 읽은 것일 수 있음 → 지우지 않음
        if linked.count >= 2 && missing.count == linked.count {
            AppLogger.shared.warn(
                "CategoryNotionSync",
                "노션 삭제 반영 건너뜀 - 연결된 \(linked.count)개가 모두 노션에 없음 planner=\(plannerId)"
            )
            return 0
        }

        var removed = 0
        for item in missing {
            do {
                try await CategoryService.shared.deleteCategory(id: item.id, removeNotionOption: false)
                removed += 1
            } catch {
                AppLogger.shared.warn("CategoryNotionSync", "노션 삭제 반영 실패 - \(error.localizedDescription)")
            }
        }
        AppLogger.shared.info(
            "CategoryNotionSync",
            "노션에서 지운 카테고리 \(removed)개 앱에서도 삭제 planner=\(plannerId)"
        )
        return removed
    }

    // MARK: - Todo sync

    func appendToPayload(_ body: inout [String: Any], todo: Todo, planner: Planner) {
        guard isSelectSyncEnabled(for: planner),
              let prop = planner.decodedTodoPropsMapping.category else { return }
        body["categoryProp"] = prop
        body["categoryPropType"] = planner.decodedTodoPropsMapping.categoryPropType ?? "select"
        body["categoryName"] = notionSyncName(for: todo.categoryId) ?? ""
    }

    func todoFetchParams(from planner: Planner) -> [String: String] {
        guard isSelectSyncEnabled(for: planner),
              let prop = planner.decodedTodoPropsMapping.category else { return [:] }
        return ["categoryProp": prop]
    }

    func notionSyncName(for categoryId: String?) -> String? {
        guard let categoryId,
              let item = try? context.fetch(
                FetchDescriptor<CategoryItem>(predicate: #Predicate { $0.id == categoryId })
              ).first else { return nil }
        guard item.statusRaw == CategoryStatus.active.rawValue,
              item.isLinkedToNotion else { return nil }
        return item.notionOptionName ?? item.name
    }

    func applyCategoryFromNotion(name: String?, plannerId: String?) -> String? {
        guard let trimmed = name?.trimmingCharacters(in: .whitespaces), !trimmed.isEmpty,
              let plannerId else { return nil }

        let all = (try? context.fetch(FetchDescriptor<CategoryItem>())) ?? []

        if let option = cachedNotionOptions(for: plannerId).first(where: {
            $0.name.trimmingCharacters(in: .whitespaces) == trimmed
        }),
           !option.id.hasPrefix("name:"),
           let idMatch = all.first(where: { item in
               item.plannerId == plannerId
                   && item.statusRaw == CategoryStatus.active.rawValue
                   && item.notionOptionId == option.id
           }) {
            return idMatch.id
        }

        let match = all.first(where: { item in
            guard item.plannerId == plannerId,
                  item.statusRaw == CategoryStatus.active.rawValue else { return false }
            let itemName = item.name.trimmingCharacters(in: .whitespaces)
            let notionName = item.notionOptionName?.trimmingCharacters(in: .whitespaces)
            return itemName == trimmed || notionName == trimmed
        })
        return match?.id
    }

    // MARK: - Category save hook

    func onCategorySaved(_ category: Category) async {
        guard category.status == .active,
              let plannerId = category.plannerId,
              let planner = PlannerService.shared.store.first(where: { $0.id == plannerId }),
              isSelectSyncEnabled(for: planner),
              let prop = planner.decodedTodoPropsMapping.category,
              let dbId = planner.notionTodoDBId,
              let token = planner.resolvedNotionToken else { return }

        if category.isLinkedToNotion {
            let optionName = category.notionOptionName ?? category.name
            _ = await addSelectOption(
                dbId: dbId, propertyName: prop, optionName: optionName, token: token
            )
            return
        }

        let trimmedName = category.name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedName.isEmpty else { return }

        let added = await addSelectOption(
            dbId: dbId, propertyName: prop, optionName: trimmedName, token: token
        )
        guard added else { return }

        await linkNewCategoryToNotionOption(
            categoryId: category.id, optionName: trimmedName, planner: planner
        )
    }

    func onCategoryMappingEnabled(
        plannerId: String,
        previousCategoryProp: String?,
        newCategoryProp: String?
    ) {
        guard newCategoryProp != nil else { return }
        Task { await syncCategoriesByName(plannerId: plannerId) }
    }

    func onCategoryDeleted(_ category: Category) async {
        guard category.isLinkedToNotion,
              let plannerId = category.plannerId,
              let planner = PlannerService.shared.store.first(where: { $0.id == plannerId }),
              isSelectSyncEnabled(for: planner),
              let prop = planner.decodedTodoPropsMapping.category,
              let dbId = planner.notionTodoDBId,
              let token = planner.resolvedNotionToken else { return }

        let rawOptionId = category.notionOptionId
        let optionId = rawOptionId?.hasPrefix("name:") == true ? nil : rawOptionId
        let optionName = category.notionOptionName ?? category.name
        guard optionId != nil || !optionName.isEmpty else { return }

        let removed = await removeSelectOption(
            dbId: dbId,
            propertyName: prop,
            optionId: optionId,
            optionName: optionName,
            propType: planner.decodedTodoPropsMapping.categoryPropType ?? "select",
            token: token
        )
        if !removed {
            AppLogger.shared.warn(
                "CategoryNotionSync",
                "노션 카테고리 옵션 삭제 실패 - \(optionName) (id: \(rawOptionId ?? "nil"))"
            )
        }
    }

    // MARK: - Private

    private func cacheNotionOptions(plannerId: String, options: [NotionCategoryOption]) {
        cachedNotionOptionsByPlannerId[plannerId] = options
    }

    private func cachedNotionOptions(for plannerId: String) -> [NotionCategoryOption] {
        cachedNotionOptionsByPlannerId[plannerId] ?? []
    }

    /// notionOptionId로 노션 옵션명 변경을 앱 카테고리 name/notionOptionName에 반영
    private func reconcileLinkedCategoryNames(
        notionOptions: [NotionCategoryOption],
        plannerItems: [CategoryItem]
    ) -> Int {
        let optionsById = Dictionary(uniqueKeysWithValues: notionOptions.map { ($0.id, $0) })
        var renamedCount = 0

        for item in plannerItems {
            guard item.statusRaw == CategoryStatus.active.rawValue,
                  item.isLinkedToNotion,
                  let optionId = item.notionOptionId,
                  !optionId.hasPrefix("name:"),
                  let option = optionsById[optionId] else { continue }

            let notionName = option.name.trimmingCharacters(in: .whitespaces)
            let storedNotionName = item.notionOptionName?.trimmingCharacters(in: .whitespaces)
            guard storedNotionName != notionName else { continue }

            item.notionOptionName = option.name
            item.name = option.name
            renamedCount += 1
        }

        return renamedCount
    }

    private func notionOptionsToImport(
        plannerItems: [CategoryItem],
        notionOptions: [NotionCategoryOption],
        archivedNames: Set<String>,
        usedOptionIds: Set<String>
    ) -> [NotionCategoryOption] {
        let existingNames = Set(
            plannerItems.map { $0.name.trimmingCharacters(in: .whitespaces) }
        )
        let linkedNames = Set(
            plannerItems.compactMap { $0.notionOptionName?.trimmingCharacters(in: .whitespaces) }
        )

        return notionOptions.filter { opt in
            let name = opt.name.trimmingCharacters(in: .whitespaces)
            guard !name.isEmpty else { return false }
            guard !usedOptionIds.contains(opt.id) else { return false }
            guard !existingNames.contains(name) else { return false }
            guard !linkedNames.contains(name) else { return false }
            guard !archivedNames.contains(name) else { return false }
            return true
        }
    }

    private func importNotionOnlyOption(
        _ option: NotionCategoryOption,
        plannerId: String,
        plannerItems: [CategoryItem],
        sortOrder: Int,
        colorHex: String
    ) {
        let name = option.name.trimmingCharacters(in: .whitespaces)
        guard !name.isEmpty else { return }
        if plannerItems.contains(where: {
            $0.notionOptionId == option.id || $0.name.trimmingCharacters(in: .whitespaces) == name
        }) { return }
        let category = Category(
            name: option.name,
            colorHex: colorHex,
            icon: suggestedIcon(name: name, plannerId: plannerId),
            plannerId: plannerId,
            notionOptionId: option.id,
            notionOptionName: option.name
        )
        context.insert(CategoryItem.from(category, sortOrder: sortOrder))
    }

    /// 노션에서 처음 불러온 카테고리: 이름으로 아이콘을 추정하고, 못 하면 플래너 안에서 겹치지 않는 아이콘.
    /// 같은 동기화 중 먼저 넣은 항목도 포함되도록 저장 전 변경분까지 조회한다.
    private func suggestedIcon(name: String, plannerId: String) -> String {
        let items = (try? context.fetch(FetchDescriptor<CategoryItem>())) ?? []
        let used = Set(items.filter { $0.plannerId == plannerId }.map(\.icon))
        return Category.suggestedIcon(for: name, excluding: used)
    }

    private func linkedOptionIds(plannerId: String) -> [String] {
        let all = (try? context.fetch(FetchDescriptor<CategoryItem>())) ?? []
        return all.compactMap { item in
            guard item.plannerId == plannerId, let id = item.notionOptionId else { return nil }
            return id
        }
    }

    private func removeSelectOption(
        dbId: String,
        propertyName: String,
        optionId: String?,
        optionName: String,
        propType: String,
        token: String
    ) async -> Bool {
        guard !dbId.isEmpty, !propertyName.isEmpty,
              let url = URL(string: "\(BackendBaseURL.resolved)/api/notion/databases/\(dbId)/remove-select-option") else {
            return false
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        var body: [String: String] = [
            "propertyName": propertyName,
            "optionName": optionName,
            "propType": propType
        ]
        if let optionId { body["optionId"] = optionId }
        guard let bodyData = try? JSONEncoder().encode(body) else { return false }
        request.httpBody = bodyData

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse else { return false }
            guard http.statusCode == 200 else {
                let bodyText = String(data: data, encoding: .utf8) ?? ""
                AppLogger.shared.warn(
                    "CategoryNotionSync",
                    "노션 select 옵션 삭제 실패 - HTTP \(http.statusCode): \(propertyName)/\(optionName) \(bodyText.prefix(120))"
                )
                return false
            }
            return true
        } catch {
            AppLogger.shared.warn(
                "CategoryNotionSync",
                "노션 select 옵션 삭제 실패 - \(propertyName)/\(optionName): \(error.localizedDescription)"
            )
            return false
        }
    }

    private func linkNewCategoryToNotionOption(
        categoryId: String,
        optionName: String,
        planner: Planner
    ) async {
        let notionOptions = await fetchNotionOptions(planner: planner)
        let trimmed = optionName.trimmingCharacters(in: .whitespacesAndNewlines)
        if let option = notionOptions.first(where: {
            $0.name.trimmingCharacters(in: .whitespacesAndNewlines) == trimmed
        }) {
            await persistNotionLink(
                categoryId: categoryId,
                optionId: option.id,
                optionName: option.name,
                plannerId: planner.id
            )
            return
        }

        AppLogger.shared.warn(
            "CategoryNotionSync",
            "옵션 추가 후 노션 옵션 ID 조회 실패 - '\(trimmed)', name: 접두사 fallback 저장"
        )
        await persistNotionLink(
            categoryId: categoryId,
            optionId: "name:\(trimmed)",
            optionName: trimmed,
            plannerId: planner.id
        )
    }

    private func persistNotionLink(
        categoryId: String,
        optionId: String,
        optionName: String,
        plannerId: String
    ) async {
        let id = categoryId
        let descriptor = FetchDescriptor<CategoryItem>(predicate: #Predicate { $0.id == id })
        guard let item = try? context.fetch(descriptor).first else {
            AppLogger.shared.warn("CategoryNotionSync", "노션 연결 저장 실패 - CategoryItem 없음 id:\(categoryId)")
            return
        }
        item.notionOptionId = optionId
        item.notionOptionName = optionName
        recentlyLinkedAt[categoryId] = Date()
        try? context.save()
        await CategoryService.shared.refresh()
        AppLogger.shared.info(
            "CategoryNotionSync",
            "카테고리 노션 연결 저장 - \(optionName) optionId:\(optionId) planner:\(plannerId)"
        )
    }

    private func addSelectOption(
        dbId: String,
        propertyName: String,
        optionName: String,
        token: String
    ) async -> Bool {
        let trimmedName = optionName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !dbId.isEmpty, !propertyName.isEmpty, !trimmedName.isEmpty else {
            AppLogger.shared.warn(
                "CategoryNotionSync",
                "노션 select 옵션 추가 스킵 - dbId/propertyName/optionName 누락"
            )
            return false
        }

        let path = "/api/notion/databases/\(dbId)/add-select-option"
        let body = AddSelectOptionRequest(propertyName: propertyName, optionName: trimmedName)

        do {
            let _: AddSelectOptionResponse = try await APIClient.shared.post(path, body: body, token: token)
            return true
        } catch let error as APIError {
            AppLogger.shared.warn(
                "CategoryNotionSync",
                "노션 select 옵션 추가 실패 - \(propertyName)/\(trimmedName): \(error.localizedDescription)"
            )
            return false
        } catch {
            AppLogger.shared.warn(
                "CategoryNotionSync",
                "노션 select 옵션 추가 실패 - \(propertyName)/\(trimmedName): \(error.localizedDescription)"
            )
            return false
        }
    }
}

// MARK: - API Request / Response

private struct AddSelectOptionRequest: Encodable {
    let propertyName: String
    let optionName: String
}

private struct AddSelectOptionResponse: Decodable {
    let success: Bool?
}

private struct CategoryPropertiesResponse: Decodable {
    let properties: [PropItem]
    struct PropItem: Decodable {
        let id: String
        let name: String
        let type: String
        let options: [String]?
        let selectOptions: [SelectOptionItem]?
        struct SelectOptionItem: Decodable {
            let id: String
            let name: String
        }
    }
}
