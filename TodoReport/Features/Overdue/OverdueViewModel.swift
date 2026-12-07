import Foundation
import SwiftUI

/// 「미완료 모아보기」 시트 (투두 탭 ⋯ 메뉴). 무료.
/// 오늘하기·완료·날짜 변경·수집함으로·삭제, 여러 개 골라 오늘하기·완료·삭제
@Observable
final class OverdueViewModel {
    /// 완료 체크 뒤 줄이 사라지기까지 (체크된 모습을 잠깐 보여 준다)
    private static let completedRowRemovalDelay: Duration = .milliseconds(700)

    private(set) var todos: [Todo] = []
    private(set) var categories: [Category] = []
    private(set) var hasLoaded = false
    private(set) var expandedBuckets: Set<OverdueAgeBucket> = []

    private(set) var isSelecting = false
    private(set) var selectedIds: Set<String> = []

    var showDeleteAlert = false
    private var pendingDeleteTodo: Todo?
    var showBulkDeleteAlert = false
    private(set) var pendingBulkDeleteIds: [String] = []
    var showReadOnlyAlert = false

    private let service = OverdueService()
    private let todoService = TodoService.shared

    private var isCurrentPlannerReadOnly: Bool {
        PlannerService.shared.selectedPlanner?.isReadOnly == true
    }

    private var today: Date { Calendar.current.startOfDay(for: .now) }

    // MARK: - 목록

    var isEmpty: Bool { todos.isEmpty }

    /// 칸 안에서는 최근 날짜가 위. 같은 날은 투두 탭 순서(`listSortKey`)
    func todos(in bucket: OverdueAgeBucket) -> [Todo] {
        let now = today
        return todos
            .filter { todo in
                guard let date = todo.date else { return false }
                return OverdueAgeBucket.bucket(for: date, today: now) == bucket
            }
            .sorted { lhs, rhs in
                let l = lhs.date ?? .distantPast
                let r = rhs.date ?? .distantPast
                if !Calendar.current.isDate(l, inSameDayAs: r) { return l > r }
                return lhs.listSortKey < rhs.listSortKey
            }
    }

    func isExpanded(_ bucket: OverdueAgeBucket) -> Bool {
        bucket == .recent || expandedBuckets.contains(bucket)
    }

    func toggleBucket(_ bucket: OverdueAgeBucket) {
        guard bucket != .recent else { return }
        if expandedBuckets.contains(bucket) {
            expandedBuckets.remove(bucket)
            // 접은 칸에서 고른 것은 보이지 않으니 고르기에서 뺀다
            let hiddenIds = Set(todos(in: bucket).map(\.id))
            selectedIds.subtract(hiddenIds)
        } else {
            expandedBuckets.insert(bucket)
        }
    }

    @MainActor
    func load() async {
        todos = service.fetchOverdueTodos()
        categories = await CategoryService.shared.fetchCategories()
        hasLoaded = true
    }

    @MainActor
    func reload() async {
        todos = service.fetchOverdueTodos()
        selectedIds = selectedIds.intersection(Set(todos.map(\.id)))
    }

    // MARK: - 한 줄 동작

    func toggleComplete(_ todo: Todo) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        guard let index = todos.firstIndex(where: { $0.id == todo.id }) else { return }
        var updated = todos[index]
        updated.isCompleted.toggle()
        updated.completedAt = updated.isCompleted ? .now : nil
        updated.markLocallyModified()
        todos[index] = updated
        let saved = updated
        Task { @MainActor in
            try? await todoService.updateTodo(saved)
            guard saved.isCompleted else { return }
            try? await Task.sleep(for: Self.completedRowRemovalDelay)
            // 그사이 다시 체크를 풀었으면 남긴다
            guard todos.first(where: { $0.id == saved.id })?.isCompleted == true else { return }
            withAnimation(.easeInOut(duration: 0.3)) {
                todos.removeAll { $0.id == saved.id }
            }
        }
        if updated.isCompleted {
            registerUndo(originals: [todo], confirmTitle: String(localized: "'\(todo.title)' 완료를 되돌릴까요?"))
        }
    }

    func moveToToday(_ todo: Todo) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        applyDate(today, to: [todo])
        registerUndo(originals: [todo], confirmTitle: String(localized: "'\(todo.title)' 날짜를 원래대로 되돌릴까요?"))
    }

    func changeDate(_ todo: Todo, to newDate: Date) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        applyDate(Calendar.current.startOfDay(for: newDate), to: [todo])
        registerUndo(originals: [todo], confirmTitle: String(localized: "'\(todo.title)' 날짜를 원래대로 되돌릴까요?"))
    }

    /// 투두 탭 「수집함으로 보내기」와 같게: 날짜·시간·알림을 비우고 수집함 최근 구역으로
    func sendToInbox(_ todo: Todo) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        var updated = todo
        let hadAlarm = updated.alarmOffset != nil
        updated.date = nil
        updated.scheduledTime = nil
        updated.alarmOffset = nil
        updated.snoozedUntil = Date.now.addingTimeInterval(-1)
        updated.markLocallyModified()
        if hadAlarm {
            TodoNotificationManager.shared.cancel(for: todo.id)
        }
        withAnimation(.easeInOut(duration: 0.3)) {
            todos.removeAll { $0.id == todo.id }
        }
        Task { try? await todoService.updateTodo(updated) }
        registerUndo(originals: [todo], confirmTitle: String(localized: "'\(todo.title)' 위치를 원래대로 되돌릴까요?"))
    }

    /// 스와이프·메뉴 삭제: 확인 없이 지우고 「실행 취소」 배너 + 흔들기
    func deleteWithUndo(_ todo: Todo) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        delete(todo, showsUndoBanner: true)
    }

    /// 편집 화면의 삭제 — 확인 창을 거친다
    func requestDelete(_ todo: Todo) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        pendingDeleteTodo = todo
        showDeleteAlert = true
    }

    func confirmDelete() {
        guard let todo = pendingDeleteTodo else { return }
        pendingDeleteTodo = nil
        delete(todo, showsUndoBanner: false)
    }

    func cancelDelete() {
        pendingDeleteTodo = nil
    }

    /// 편집 화면 저장. 반복을 새로 켜면 투두 탭·수집함과 같은 방식으로 반복을 시작한다 (그 뒤 목록에서 빠짐)
    func saveEdit(_ updated: Todo) {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        var saved = updated
        saved.markLocallyModified()
        let shouldStartSeries = saved.recurrenceId == nil && saved.recurrenceRule != nil
        Task { @MainActor in
            do {
                if shouldStartSeries {
                    saved.recurrenceId = UUID().uuidString
                    try RecurringTodoManager.shared.adoptExistingTodoAsSeriesOrigin(saved)
                    try await todoService.updateTodo(saved)
                    await RecurringTodoManager.shared.materializeDue()
                } else {
                    try await todoService.updateTodo(saved)
                }
            } catch {
                AppLogger.shared.error("Overdue", "할 일 저장 실패 \(error.localizedDescription)")
            }
            await reload()
        }
    }

    // MARK: - 여러 개 고르기

    var hasSelection: Bool { !selectedIds.isEmpty }

    /// 화면에 펼쳐진 줄 (최근 7일 + 펼친 칸). 전체 선택은 이것만 — 접힌 칸 수백 개까지 오늘로 옮겨지지 않게
    var visibleTodos: [Todo] {
        OverdueAgeBucket.allCases.filter(isExpanded).flatMap { todos(in: $0) }
    }

    var isAllSelected: Bool {
        let visible = visibleTodos
        return !visible.isEmpty && visible.allSatisfy { selectedIds.contains($0.id) }
    }

    var bulkDeleteAlertTitle: String {
        let count = pendingBulkDeleteIds.count
        if count == 1 {
            return String(localized: "이 할 일을 삭제할까요?")
        }
        return String(localized: "선택한 \(count)개의 할 일을 삭제할까요?")
    }

    func enterSelection() {
        isSelecting = true
        selectedIds = []
    }

    func exitSelection() {
        isSelecting = false
        selectedIds = []
        pendingBulkDeleteIds = []
        showBulkDeleteAlert = false
    }

    func toggleSelection(id: String) {
        guard isSelecting else { return }
        if selectedIds.contains(id) {
            selectedIds.remove(id)
        } else {
            selectedIds.insert(id)
        }
    }

    func isSelected(_ id: String) -> Bool {
        selectedIds.contains(id)
    }

    func toggleSelectAll() {
        guard isSelecting else { return }
        selectedIds = isAllSelected ? [] : Set(visibleTodos.map(\.id))
    }

    /// 고른 것 모두 오늘로. 되돌리기는 한 번에 전부
    func moveSelectedToToday() {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        let originals = selectedTodos
        guard !originals.isEmpty else { return }
        applyDate(today, to: originals)
        exitSelection()
        if originals.count == 1, let only = originals.first {
            registerUndo(originals: originals, confirmTitle: String(localized: "'\(only.title)' 날짜를 원래대로 되돌릴까요?"))
        } else {
            registerUndo(
                originals: originals,
                confirmTitle: String(localized: "할 일 \(originals.count)개를 원래 날짜로 되돌릴까요?"),
                bannerMessage: String(localized: "할 일 \(originals.count)개를 오늘로 옮겼어요.")
            )
        }
    }

    func completeSelected() {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        let originals = selectedTodos.filter { !$0.isCompleted }
        guard !originals.isEmpty else { return }
        for todo in originals {
            var updated = todo
            updated.isCompleted = true
            updated.completedAt = .now
            updated.markLocallyModified()
            Task { try? await todoService.updateTodo(updated) }
        }
        let ids = Set(originals.map(\.id))
        withAnimation(.easeInOut(duration: 0.3)) {
            todos.removeAll { ids.contains($0.id) }
        }
        exitSelection()
        if originals.count == 1, let only = originals.first {
            registerUndo(originals: originals, confirmTitle: String(localized: "'\(only.title)' 완료를 되돌릴까요?"))
        } else {
            registerUndo(
                originals: originals,
                confirmTitle: String(localized: "할 일 \(originals.count)개 완료를 되돌릴까요?")
            )
        }
    }

    func requestDeleteSelected() {
        guard !isCurrentPlannerReadOnly else { showReadOnlyAlert = true; return }
        let ids = selectedTodos.map(\.id)
        guard !ids.isEmpty else { return }
        pendingBulkDeleteIds = ids
        showBulkDeleteAlert = true
    }

    func cancelBulkDelete() {
        pendingBulkDeleteIds = []
    }

    /// 여러 개 삭제는 확인 창을 거치고 되돌리지 않는다 (삭제·되돌리기 원칙)
    func confirmBulkDelete() {
        let ids = Set(pendingBulkDeleteIds)
        pendingBulkDeleteIds = []
        withAnimation(.easeInOut(duration: 0.3)) {
            todos.removeAll { ids.contains($0.id) }
        }
        for id in ids {
            Task { try? await todoService.deleteTodo(id: id) }
        }
        exitSelection()
    }

    func cancelReadOnlyAlert() {
        showReadOnlyAlert = false
    }

    // MARK: - Private

    private var selectedTodos: [Todo] {
        todos.filter { selectedIds.contains($0.id) }
    }

    /// 날짜만 바꾼다 (시:분은 유지). 미룬 기록은 `TodoService.updateTodo` → `trackPostpone`이 남긴다
    private func applyDate(_ newDate: Date, to originals: [Todo]) {
        let ids = Set(originals.map(\.id))
        withAnimation(.easeInOut(duration: 0.3)) {
            todos.removeAll { ids.contains($0.id) }
        }
        for todo in originals {
            var moved = todo
            TodoScheduledTime.applyingDateChange(to: &moved, newDate: newDate)
            moved.markLocallyModified()
            let captured = moved
            Task { try? await todoService.updateTodo(captured) }
        }
    }

    private func delete(_ todo: Todo, showsUndoBanner: Bool) {
        let snapshot = todoService.todoSnapshot(id: todo.id) ?? todo
        withAnimation(.easeInOut(duration: 0.3)) {
            todos.removeAll { $0.id == todo.id }
        }
        Task { try? await todoService.deleteTodo(id: todo.id) }
        AppUndoCenter.shared.register(
            confirmTitle: String(localized: "'\(snapshot.title)' 삭제를 되돌릴까요?"),
            bannerMessage: showsUndoBanner ? String(localized: "할 일을 삭제했어요.") : nil,
            bannerScope: .overdue
        ) { [weak self] in
            try? await TodoService.shared.restoreDeletedTodo(snapshot)
            await self?.reload()
        }
    }

    /// 바꾸기 전 모습으로 되돌린다 (`updateTodo` 평소 경로, 여러 개면 한 번에)
    private func registerUndo(originals: [Todo], confirmTitle: String, bannerMessage: String? = nil) {
        AppUndoCenter.shared.register(
            confirmTitle: confirmTitle,
            bannerMessage: bannerMessage,
            bannerScope: .overdue
        ) { [weak self] in
            for original in originals {
                var restored = original
                restored.markLocallyModified()
                try? await TodoService.shared.updateTodo(restored)
            }
            await self?.reload()
        }
    }
}
