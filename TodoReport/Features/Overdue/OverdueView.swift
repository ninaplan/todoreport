import SwiftUI

/// 「미완료 모아보기」 — 지난 날짜의 미완료 할 일을 모아 오늘로 옮기거나 정리한다 (투두 탭 ⋯ 메뉴에서 열림)
struct OverdueView: View {
    @State private var viewModel = OverdueViewModel()
    @Environment(\.dismiss) private var dismiss

    @State private var changingDateTodo: Todo?
    @State private var editingTodo: Todo?
    @State private var hapticSuccessTrigger = false
    @State private var hapticWarningTrigger = false

    var body: some View {
        @Bindable var vm = viewModel
        List {
            if viewModel.hasLoaded && viewModel.isEmpty {
                emptySection
            } else {
                if viewModel.hasLoaded && viewModel.todos(in: .recent).isEmpty {
                    recentClearedSection
                }
                recentSection
                collapsibleSections
            }
        }
        // 고르는 동안 위에 고정되는 바 (노션처럼 고르면 동작 버튼이 나타남)
        .safeAreaBar(edge: .top) {
            if viewModel.isSelecting {
                selectionBar
            }
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
        .listStyle(.plain)
        .environment(\.defaultMinListRowHeight, 0)
        .task { await viewModel.load() }
        .undoBannerHost(.overdue)
        .navigationTitle("미완료 모아보기")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { toolbarContent }
        .sheet(item: $changingDateTodo) { todo in
            TodoDateChangeSheet(initialDate: Calendar.current.startOfDay(for: .now)) { newDate in
                viewModel.changeDate(todo, to: newDate)
                hapticSuccessTrigger.toggle()
            }
            .presentationDragIndicator(.visible)
        }
        .sheet(item: $editingTodo) { todo in
            TodoEditSheet(
                todo: todo,
                categories: viewModel.categories,
                onSave: { updated in
                    viewModel.saveEdit(updated)
                    hapticSuccessTrigger.toggle()
                },
                onDeleteTapped: { deleting in
                    editingTodo = nil
                    viewModel.requestDelete(deleting)
                }
            )
            .presentationDragIndicator(.visible)
        }
        .alert("이 할 일을 삭제할까요?", isPresented: $vm.showDeleteAlert) {
            Button("삭제", role: .destructive) { viewModel.confirmDelete() }
            Button("취소", role: .cancel) { viewModel.cancelDelete() }
        }
        .alert(viewModel.bulkDeleteAlertTitle, isPresented: $vm.showBulkDeleteAlert) {
            Button("삭제", role: .destructive) { viewModel.confirmBulkDelete() }
            Button("취소", role: .cancel) { viewModel.cancelBulkDelete() }
        }
        .alert("읽기 전용 플래너", isPresented: $vm.showReadOnlyAlert) {
            Button("확인", role: .cancel) { viewModel.cancelReadOnlyAlert() }
        } message: {
            Text("이 플래너는 읽기 전용이에요. Pro를 구독하면 다시 쓸 수 있어요.")
        }
        .sensoryFeedback(.success, trigger: hapticSuccessTrigger)
        .sensoryFeedback(.warning, trigger: hapticWarningTrigger)
    }

    // MARK: - Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button("닫기") {
                viewModel.exitSelection()
                dismiss()
            }
            .toolbarSecondaryActionStyle()
        }
        ToolbarItem(placement: .topBarTrailing) {
            Button(viewModel.isSelecting ? "완료" : "편집") {
                if viewModel.isSelecting {
                    viewModel.exitSelection()
                } else {
                    viewModel.enterSelection()
                }
            }
            .toolbarPrimaryActionStyle(isEnabled: viewModel.isSelecting || !viewModel.isEmpty)
            .disabled(!viewModel.isSelecting && viewModel.isEmpty)
        }
    }

    // MARK: - Sections

    private var emptySection: some View {
        Section {
            clearedState(title: "지난 할 일을 모두 완료하셨어요.")
        }
    }

    /// 최근 7일은 비었지만 더 오래된 할 일이 남아 있을 때 — 위에 칭찬, 아래 칸은 그대로
    private var recentClearedSection: some View {
        Section {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "checkmark.seal")
                    .font(.subheadline)
                    .foregroundStyle(.tertiary)
                VStack(alignment: .leading, spacing: 2) {
                    Text("최근 7일 할 일을 모두 완료하셨어요.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text("밀린 일 없이 가볍게 시작해 봐요!")
                        .font(.footnote)
                        .foregroundStyle(.tertiary)
                }
                Spacer(minLength: 0)
            }
            .padding(.vertical, 12)
            .listRowInsets(EdgeInsets(top: 4, leading: 24, bottom: 4, trailing: 24))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }

    private func clearedState(title: LocalizedStringKey) -> some View {
        ContentUnavailableView {
            VStack(spacing: 8) {
                Image(systemName: "checkmark.seal")
                    .font(.title3.weight(.regular))
                    .foregroundStyle(.tertiary)
                Text(title)
                    .font(.body)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        } description: {
            Text("밀린 일 없이 가볍게 시작해 봐요!")
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    /// 왼쪽: 전체 선택 네모 + 개수. 오른쪽: 하나라도 고르면 오늘하기·완료·삭제 버튼이 나타남
    private var selectionBar: some View {
        HStack(spacing: 8) {
            Button {
                viewModel.toggleSelectAll()
            } label: {
                HStack(spacing: 8) {
                    OverdueSelectionCheckbox(isSelected: viewModel.isAllSelected)
                        .frame(height: UIFont.preferredFont(forTextStyle: .body).lineHeight)
                        .accessibilityHidden(true)
                    if viewModel.selectedIds.isEmpty {
                        Text("전체 선택")
                            .font(.body)
                            .foregroundStyle(.primary)
                    } else {
                        Text("\(viewModel.selectedIds.count)개 선택됨")
                            .font(.body)
                            .foregroundStyle(.primary)
                            .monospacedDigit()
                    }
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(String(localized: "전체 선택"))
            .accessibilityValue(
                viewModel.isAllSelected ? String(localized: "선택됨") : String(localized: "선택 안 됨")
            )

            Spacer(minLength: 0)

            if viewModel.hasSelection {
                // 버튼 3개를 알약 하나에
                HStack(spacing: 0) {
                    selectionActionButton(title: String(localized: "오늘하기"), systemImage: "sun.max") {
                        viewModel.moveSelectedToToday()
                        hapticSuccessTrigger.toggle()
                    }
                    selectionActionButton(title: String(localized: "완료"), systemImage: "checkmark.circle") {
                        viewModel.completeSelected()
                        hapticSuccessTrigger.toggle()
                    }
                    selectionActionButton(title: String(localized: "삭제"), systemImage: "trash", role: .destructive) {
                        viewModel.requestDeleteSelected()
                        if viewModel.showBulkDeleteAlert {
                            hapticWarningTrigger.toggle()
                        }
                    }
                }
                .padding(.horizontal, 4)
                .background(Color(.secondarySystemFill), in: Capsule())
                .transition(.opacity.combined(with: .move(edge: .trailing)))
            }
        }
        .animation(.easeOut(duration: 0.2), value: viewModel.hasSelection)
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
    }

    /// 알약 안의 아이콘 버튼 (글자는 VoiceOver용)
    private func selectionActionButton(
        title: String,
        systemImage: String,
        role: ButtonRole? = nil,
        action: @escaping () -> Void
    ) -> some View {
        Button(role: role, action: action) {
            Image(systemName: systemImage)
                .font(.body)
                .foregroundStyle(role == .destructive ? Color.red : Color.primary)
                .frame(width: 40, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(title)
    }

    @ViewBuilder
    private var recentSection: some View {
        let recent = viewModel.todos(in: .recent)
        if !recent.isEmpty {
            Section {
                rows(for: recent)
            }
        }
    }

    private var collapsibleSections: some View {
        ForEach(OverdueAgeBucket.collapsibleCases) { bucket in
            let bucketTodos = viewModel.todos(in: bucket)
            if !bucketTodos.isEmpty {
                Section {
                    Button {
                        withAnimation { viewModel.toggleBucket(bucket) }
                    } label: {
                        OverdueBucketHeader(
                            title: bucket.headerTitle,
                            count: bucketTodos.count,
                            isExpanded: viewModel.isExpanded(bucket)
                        )
                    }
                    .buttonStyle(.plain)
                    .listRowInsets(EdgeInsets(top: 20, leading: 24, bottom: 8, trailing: 24))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)

                    if viewModel.isExpanded(bucket) {
                        rows(for: bucketTodos)
                    }
                }
            }
        }
    }

    private func rows(for todos: [Todo]) -> some View {
        ForEach(todos) { todo in
            OverdueInteractiveRow(
                todo: todo,
                isSelectionMode: viewModel.isSelecting,
                isSelected: viewModel.isSelected(todo.id),
                onCheckboxTap: {
                    withAnimation(.easeInOut(duration: 0.3)) {
                        viewModel.toggleComplete(todo)
                    }
                    hapticSuccessTrigger.toggle()
                },
                onTitleTap: { editingTodo = todo },
                onToggleSelection: { viewModel.toggleSelection(id: todo.id) },
                onAction: { perform($0, for: todo) }
            )
            .listRowInsets(EdgeInsets(top: 4, leading: 24, bottom: 4, trailing: 24))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
    }

    private func perform(_ action: OverdueRowAction, for todo: Todo) {
        switch action {
        case .edit:
            editingTodo = todo
        case .moveToToday:
            viewModel.moveToToday(todo)
            hapticSuccessTrigger.toggle()
        case .changeDate:
            changingDateTodo = todo
        case .sendToInbox:
            viewModel.sendToInbox(todo)
            hapticSuccessTrigger.toggle()
        case .delete:
            viewModel.deleteWithUndo(todo)
        }
    }
}
