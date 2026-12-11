import SwiftUI

/// 블록을 눌렀을 때 뜨는 팝업 (B안).
/// 위: ✕ · 할 일 이름(바로 고치기) · ✓ / 시작·종료 줄: [종 | 시각] 알약, 시각을 누르면 아래에 휠
/// / 카테고리 칩 / 메모 (여러 줄) / 삭제 (블록만 또는 할 일까지)
/// 이름·카테고리·메모는 할 일 자체를 바꾼다 → 투두 탭·노션에도 반영
/// 묶음 블록이면 이름·카테고리는 묶음 것, 메모 자리에 묶은 할 일 체크 목록(체크는 바로 저장), 삭제는 블록만
struct TimeBlockEditPopup: View {
    let entry: TimeBlockEntry
    /// 일과 시간. 고른 시각을 그날 화면의 분으로 바꿀 때 쓴다 (범위가 새벽까지면 01:00 = 다음 날)
    let dayRange: TimeBlockDayRange
    /// 고를 수 있는 카테고리 (이 플래너)
    let categories: [Category]
    /// 블록의 메모·「+ 메모 추가」로 열었으면 메모 칸에 바로 커서
    var focusesMemo: Bool = false
    let onSave: (TimeBlockEditResult) -> Void
    let onDelete: () -> Void
    /// 할 일까지 삭제 (반복이면 이번 것만 / 이후 모두)
    let onDeleteTodo: (TimeBlockTodoDeleteScope) -> Void
    /// 묶음 블록 안 할 일 체크 (할 일 id)
    let onToggleBundleTodo: (String) -> Void
    /// 「＋ 할 일 추가」 목록 (그날 할 일 중 묶음에 없는 것)
    let bundleAddableTodos: [TodoBundleTodo]
    /// 그 중 그날 다른 블록에 이미 넣은 할 일 (흐리게 — 다시 넣을 수는 있음)
    var bundleAddablePlacedIds: Set<String> = []
    /// 「＋ 할 일 추가」를 펼칠 때 목록 불러오기
    let onRequestBundleAddables: () -> Void
    let onAddBundleTodo: (String) -> Void
    /// 새 할 일을 만들어 묶음에 넣기 (제목)
    let onAddNewBundleTodo: (String) -> Void
    /// 묶음에서 빼기 (할 일은 그대로)
    let onRemoveBundleTodo: (String) -> Void
    /// 일반 블록에 할 일을 더해 묶음 블록으로 (할 일 id, 고치던 내용 — 먼저 저장)
    let onAddTodoToSingle: (String, TimeBlockEditResult?) -> Void
    /// 일반 블록에 새 할 일을 만들어 묶음 블록으로 (제목, 고치던 내용)
    let onAddNewTodoToSingle: (String, TimeBlockEditResult?) -> Void
    /// 시작 줄 「지금 시작」을 보일지 / 종료 줄 「지금 끝내기」를 보일지
    var canStartNow: Bool = false
    var canFinishNow: Bool = false
    /// 「지금 시작」·「지금 끝내기」 (고치던 내용 — 먼저 저장)
    let onStartNow: (TimeBlockEditResult?) -> Void
    let onFinishNow: (TimeBlockEditResult?) -> Void
    let onClose: () -> Void

    @State private var start: Date
    @State private var end: Date
    @State private var startAlarm: Bool
    @State private var endAlarm: Bool
    @State private var title: String
    @State private var categoryId: String?
    @State private var memo: String
    /// 휠이 펼쳐진 시각 (한 번에 하나)
    @State private var expandedTime: TimeField?
    @FocusState private var isMemoFocused: Bool
    /// 삭제 선택 창 (블록만 / 할 일까지)
    @State private var showDeleteOptions = false
    /// 묶음 「＋ 할 일 추가」 펼침
    @State private var showsBundleAdd = false
    @State private var newBundleTodoTitle = ""
    /// 할 일을 묶기·추가·빼기·체크했는지 — 바로 저장되지만 ✓도 진하게 해서 「저장됐나?」 헷갈리지 않게
    @State private var didChangeTodos: Bool

    private enum TimeField {
        case start
        case end
    }

    init(
        entry: TimeBlockEntry,
        dayRange: TimeBlockDayRange,
        categories: [Category],
        focusesMemo: Bool = false,
        onSave: @escaping (TimeBlockEditResult) -> Void,
        onDelete: @escaping () -> Void,
        onDeleteTodo: @escaping (TimeBlockTodoDeleteScope) -> Void,
        onToggleBundleTodo: @escaping (String) -> Void = { _ in },
        bundleAddableTodos: [TodoBundleTodo] = [],
        bundleAddablePlacedIds: Set<String> = [],
        onRequestBundleAddables: @escaping () -> Void = {},
        onAddBundleTodo: @escaping (String) -> Void = { _ in },
        onAddNewBundleTodo: @escaping (String) -> Void = { _ in },
        onRemoveBundleTodo: @escaping (String) -> Void = { _ in },
        onAddTodoToSingle: @escaping (String, TimeBlockEditResult?) -> Void = { _, _ in },
        onAddNewTodoToSingle: @escaping (String, TimeBlockEditResult?) -> Void = { _, _ in },
        startsWithBundleAdd: Bool = false,
        canStartNow: Bool = false,
        canFinishNow: Bool = false,
        onStartNow: @escaping (TimeBlockEditResult?) -> Void = { _ in },
        onFinishNow: @escaping (TimeBlockEditResult?) -> Void = { _ in },
        onClose: @escaping () -> Void
    ) {
        self.entry = entry
        self.dayRange = dayRange
        self.categories = categories
        self.focusesMemo = focusesMemo
        self.onSave = onSave
        self.onDelete = onDelete
        self.onDeleteTodo = onDeleteTodo
        self.onToggleBundleTodo = onToggleBundleTodo
        self.bundleAddableTodos = bundleAddableTodos
        self.bundleAddablePlacedIds = bundleAddablePlacedIds
        self.onRequestBundleAddables = onRequestBundleAddables
        self.onAddBundleTodo = onAddBundleTodo
        self.onAddNewBundleTodo = onAddNewBundleTodo
        self.onRemoveBundleTodo = onRemoveBundleTodo
        self.onAddTodoToSingle = onAddTodoToSingle
        self.onAddNewTodoToSingle = onAddNewTodoToSingle
        self.canStartNow = canStartNow
        self.canFinishNow = canFinishNow
        self.onStartNow = onStartNow
        self.onFinishNow = onFinishNow
        self.onClose = onClose
        _showsBundleAdd = State(initialValue: startsWithBundleAdd)
        // 일반 블록에 할 일을 더해 묶음으로 바뀌며 새로 그린 팝업이면 이미 바뀐 것
        _didChangeTodos = State(initialValue: startsWithBundleAdd)
        _start = State(initialValue: TimeBlockLayout.date(day: entry.block.day, minute: entry.block.startMinute))
        _end = State(initialValue: TimeBlockLayout.date(day: entry.block.day, minute: entry.block.endMinute))
        _startAlarm = State(initialValue: entry.block.alarmEnabled)
        _endAlarm = State(initialValue: entry.block.endAlarmEnabled)
        // 묶음은 직접 쓴 이름만 칸에 넣고, 기본 이름은 연한 안내로 (비워 두면 기본 이름을 계속 따라감)
        _title = State(initialValue: entry.bundle.map { $0.customTitle ?? "" } ?? entry.title)
        _categoryId = State(initialValue: entry.categoryId)
        _memo = State(initialValue: entry.memo ?? "")
    }

    private var startMinute: Int { dayRange.pageMinute(of: start) }
    private var endMinute: Int { dayRange.pageEndMinute(of: end, start: startMinute) }

    /// 날짜 부분은 무시하고 시각만 비교 (종료 01:00이 다음 날일 수 있음)
    private var isTimeValid: Bool { endMinute > startMinute }
    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedMemo: String { memo.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isBundle: Bool { entry.bundle != nil }
    /// 묶음은 이름을 비워도 된다 (기본 이름)
    private var isValid: Bool { isTimeValid && (isBundle || !trimmedTitle.isEmpty) }
    /// 처음 연 이름 (묶음은 직접 쓴 이름, 없으면 빈 글)
    private var initialTitle: String { entry.bundle.map { $0.customTitle ?? "" } ?? entry.title }
    private var accent: Color { AppTheme.shared.accent }

    /// 처음 연 값과 달라졌는지 → 저장 ✓를 진하게
    private var hasChanges: Bool {
        startMinute != entry.block.startMinute
            || endMinute != entry.block.endMinute
            || startAlarm != entry.block.alarmEnabled
            || endAlarm != entry.block.endAlarmEnabled
            || trimmedTitle != initialTitle
            || categoryId != entry.categoryId
            || trimmedMemo != (entry.memo ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool { isValid && (hasChanges || didChangeTodos) }

    /// 일반 블록에서 할 일을 더해 묶기 전에 먼저 저장할 고치던 내용 (안 고쳤거나 이름이 비었으면 nil)
    private var pendingEdit: TimeBlockEditResult? {
        guard hasChanges, !trimmedTitle.isEmpty else { return nil }
        return TimeBlockEditResult(
            start: start,
            end: end,
            startAlarm: startAlarm,
            endAlarm: endAlarm,
            title: trimmedTitle,
            categoryId: categoryId,
            memo: trimmedMemo
        )
    }

    /// 「지금 시작」·「지금 끝내기」 전에 먼저 저장할 고치던 내용 (안 고쳤거나 저장할 수 없는 값이면 nil).
    /// 묶음도 포함 (이름을 비워도 됨)
    private var pendingForNowAction: TimeBlockEditResult? {
        guard hasChanges, isValid else { return nil }
        return TimeBlockEditResult(
            start: start,
            end: end,
            startAlarm: startAlarm,
            endAlarm: endAlarm,
            title: trimmedTitle,
            categoryId: categoryId,
            memo: trimmedMemo
        )
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.25)
                .ignoresSafeArea()
                .onTapGesture(perform: onClose)
                .accessibilityHidden(true)

            VStack(spacing: 0) {
                header
                Divider()
                VStack(spacing: 12) {
                    timeRow(title: "시작", field: .start, selection: $start, alarm: $startAlarm)
                    timeRow(title: "종료", field: .end, selection: $end, alarm: $endAlarm)
                    if !isTimeValid {
                        Text("끝나는 시각은 시작 시각보다 늦어야 해요.")
                            .font(.footnote)
                            .foregroundStyle(Color(.systemRed))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    Divider()
                    categoryRow
                        // 휠이 열려 있을 때 카테고리 줄을 누르면 메뉴 대신 휠만 닫는다
                        .overlay {
                            if expandedTime != nil {
                                Color.clear
                                    .contentShape(Rectangle())
                                    .onTapGesture { expandedTime = nil }
                            }
                        }
                    if let bundle = entry.bundle {
                        bundleChecklist(bundle)
                    } else {
                        memoField
                        singleAddSection
                    }
                }
                .padding(16)
                // 휠 밖 빈 곳·글자를 누르면 휠 닫기 (휠·알약·입력칸은 자기 탭을 먼저 받는다)
                .contentShape(Rectangle())
                .onTapGesture {
                    if expandedTime != nil { expandedTime = nil }
                }
                .animation(.easeInOut(duration: 0.2), value: expandedTime)
                deleteButton
            }
            .frame(maxWidth: 340)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.15), radius: 20, y: 8)
            .padding(.horizontal, 24)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            circleButton(systemName: "xmark", label: "닫기", isProminent: false, action: onClose)
            // 탭하면 바로 이름을 고칠 수 있다 (할 일 이름 = 투두 탭과 같음)
            TextField(titlePlaceholder, text: $title, axis: .vertical)
                .font(.headline)
                .lineLimit(1...2)
                .multilineTextAlignment(.center)
                .submitLabel(.done)
                .frame(maxWidth: .infinity)
            circleButton(systemName: "checkmark", label: "저장", isProminent: canSave) {
                onSave(TimeBlockEditResult(
                    start: start,
                    end: end,
                    startAlarm: startAlarm,
                    endAlarm: endAlarm,
                    title: trimmedTitle,
                    categoryId: categoryId,
                    memo: trimmedMemo
                ))
            }
            .disabled(!canSave)
            .animation(.easeOut(duration: 0.15), value: canSave)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    private var titlePlaceholder: String {
        entry.bundle?.defaultTitle ?? String(localized: "할 일 이름")
    }

    private func circleButton(
        systemName: String,
        label: LocalizedStringKey,
        isProminent: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .bold))
                // 평소엔 연한 회색 원, 저장할 변화가 생기면(isProminent) 포인트 컬러로 채움
                .foregroundStyle(isProminent ? Color.white : Color(.secondaryLabel))
                .frame(width: 32, height: 32)
                .background(isProminent ? accent : Color(.tertiarySystemFill), in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }

    /// 시작·종료 줄: 왼쪽 이름, 오른쪽 [종 | 시각] 알약. 시각을 누르면 줄 아래에 휠
    @ViewBuilder
    private func timeRow(
        title: LocalizedStringKey,
        field: TimeField,
        selection: Binding<Date>,
        alarm: Binding<Bool>
    ) -> some View {
        let isExpanded = expandedTime == field
        VStack(spacing: 4) {
            HStack(spacing: 8) {
                Text(title)
                Spacer()
                nowButton(for: field)
                TimeBlockTimePill(
                    time: selection.wrappedValue,
                    isAlarmOn: alarm,
                    isExpanded: isExpanded,
                    onTapTime: {
                        isMemoFocused = false
                        expandedTime = isExpanded ? nil : field
                    }
                )
            }
            if isExpanded {
                // 높이를 잘라 쓰면 안 보이는 윗부분이 위 알약의 터치를 가로채 한 칸 이른 시각이 골라졌다
                // → 휠 기본 높이 그대로 쓴다
                DatePicker(title, selection: selection, displayedComponents: .hourAndMinute)
                    .labelsHidden()
                    .datePickerStyle(.wheel)
                    .transition(.opacity)
            }
        }
    }

    /// 알약 앞 「지금」 — 시작 줄은 지금 시작, 종료 줄은 지금 끝내기. 누르면 바로 저장하고 팝업이 닫힌다.
    /// 화면 글자는 둘 다 「지금」(니나 2026-12-11), VoiceOver는 무엇을 하는지 읽게 원래 이름
    @ViewBuilder
    private func nowButton(for field: TimeField) -> some View {
        switch field {
        case .start where canStartNow:
            nowCapsule(accessibilityLabel: "지금 시작") { onStartNow(pendingForNowAction) }
        case .end where canFinishNow:
            nowCapsule(accessibilityLabel: "지금 끝내기") { onFinishNow(pendingForNowAction) }
        default:
            EmptyView()
        }
    }

    /// 리포트 「Tap」 알약과 같은 모양: 기본 바탕 + 가는 진한 테두리 (다크 모드는 자동 반전)
    private func nowCapsule(accessibilityLabel: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button {
            isMemoFocused = false
            expandedTime = nil
            action()
        } label: {
            // 시각 알약보다 작고 연하게 (니나 2026-12-11). 누르는 칸은 32pt 높이 그대로
            Text("지금")
                .font(.footnote.weight(.medium))
                .foregroundStyle(Color.primary.opacity(0.6))
                .lineLimit(1)
                .padding(.horizontal, 9)
                .frame(height: 24)
                .background(Color(.systemBackground), in: Capsule())
                .overlay {
                    Capsule().strokeBorder(Color.primary.opacity(0.45), lineWidth: 0.75)
                }
                .frame(height: 32)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(accessibilityLabel))
    }

    // MARK: - 삭제 (블록만 / 할 일까지)

    /// 작은 「삭제」 글자 → iOS 선택 창에서 블록만 / 할 일까지 고른다 (선택 창이 실수 방지 확인 역할도 함)
    private var deleteButton: some View {
        Button(role: .destructive) {
            showDeleteOptions = true
        } label: {
            Text("삭제")
                .font(.subheadline)
                .foregroundStyle(Color(.systemRed))
                .padding(.horizontal, 24)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .padding(.bottom, 8)
        .confirmationDialog(
            isBundle ? Text("묶음 블록을 삭제할까요?") : Text("무엇을 삭제할까요?"),
            isPresented: $showDeleteOptions,
            titleVisibility: .visible
        ) {
            if isBundle {
                Button("묶음 블록 삭제", role: .destructive) { onDelete() }
            } else {
                deleteOptionButtons
            }
            Button("취소", role: .cancel) {}
        } message: {
            if isBundle {
                Text("묶음 블록을 지워도 할 일과 묶음은 그대로 남아요.")
            } else {
                Text("할 일을 삭제하면 투두 탭과 노션에서도 지워져요.")
            }
        }
    }

    @ViewBuilder
    private var deleteOptionButtons: some View {
        Button("블록만 삭제", role: .destructive) { onDelete() }
        if entry.recurrenceId != nil {
            Button("이 할 일만 삭제", role: .destructive) { onDeleteTodo(.single) }
            Button("이후 반복 모두 삭제", role: .destructive) { onDeleteTodo(.allFuture) }
        } else {
            Button("할 일까지 삭제", role: .destructive) { onDeleteTodo(.single) }
        }
    }

    // MARK: - 묶음 블록 할 일 목록 (체크·추가·빼기는 바로 저장 → 투두 탭·노션에도)

    private static let bundleSectionMaxHeight: CGFloat = 260
    private static let bundleRowHeight: CGFloat = 36

    private func bundleChecklist(_ bundle: TodoBundleInfo) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("할 일")
                Spacer()
                if let progress = bundle.progressText {
                    Text(verbatim: progress)
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(Color(.secondaryLabel))
                }
            }
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(alignment: .leading, spacing: 0) {
                        ForEach(bundle.todos) { todo in
                            bundleTodoRow(todo, canRemove: true)
                        }
                        bundleAddToggle
                            .id(Self.bundleAddToggleId)
                        if showsBundleAdd {
                            ForEach(bundleAddableTodos) { addableRow($0) }
                            newBundleTodoRow
                        }
                    }
                }
                .scrollBounceBehavior(.basedOnSize)
                // 높이를 SwiftUI에 맡기면(fixedSize) 펼쳐도 안 늘어나 새 줄이 아래에 숨었음 → 줄 수로 직접 계산
                .frame(height: bundleListHeight(bundle))
                // 펼치면 「할 일 추가」 줄을 맨 위로 → 펼친 목록·새 할 일 칸이 바로 보이게
                .onChange(of: showsBundleAdd) { _, isShown in
                    guard isShown else { return }
                    DispatchQueue.main.async {
                        withAnimation(.easeOut(duration: 0.18)) {
                            proxy.scrollTo(Self.bundleAddToggleId, anchor: .top)
                        }
                    }
                }
            }
        }
    }

    private static let bundleAddToggleId = "bundleAddToggle"

    /// 일반 블록 「＋ 할 일 추가」 — 고르거나 새로 쓰면 이 블록이 묶음 블록이 된다 (진행 중 블록에 할 일이 생겼을 때)
    private var singleAddSection: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                bundleAddToggle
                if showsBundleAdd {
                    ForEach(bundleAddableTodos) { addableRow($0) }
                    newBundleTodoRow
                }
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .frame(height: singleAddHeight)
    }

    private var singleAddHeight: CGFloat {
        let rows = showsBundleAdd ? bundleAddableTodos.count + 2 : 1
        return min(CGFloat(rows) * Self.bundleRowHeight, Self.singleAddMaxHeight)
    }

    private static let singleAddMaxHeight: CGFloat = 200

    /// 묶음 할 일 목록 높이: 할 일 + 「할 일 추가」 줄 (+ 펼치면 추가할 할 일·새 할 일 칸), 최대 260
    private func bundleListHeight(_ bundle: TodoBundleInfo) -> CGFloat {
        var rows = bundle.todos.count + 1
        if showsBundleAdd {
            rows += bundleAddableTodos.count + 1
        }
        return min(CGFloat(rows) * Self.bundleRowHeight, Self.bundleSectionMaxHeight)
    }

    /// ○ 체크 · 이름 · ⊖ 빼기 (2개에서 빼면 묶음이 풀려 남은 할 일의 블록이 됨)
    private func bundleTodoRow(_ todo: TodoBundleTodo, canRemove: Bool) -> some View {
        HStack(spacing: 8) {
            Button {
                expandedTime = nil
                didChangeTodos = true
                onToggleBundleTodo(todo.id)
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(todo.isCompleted ? accent.opacity(0.55) : Color(.tertiaryLabel))
                    Text(todo.title)
                        .font(.subheadline)
                        .foregroundStyle(todo.isCompleted ? Color(.secondaryLabel) : Color(.label))
                        .strikethrough(todo.isCompleted, color: Color(.secondaryLabel))
                        .lineLimit(1)
                    Spacer(minLength: 0)
                }
                .frame(height: Self.bundleRowHeight)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .sensoryFeedback(.success, trigger: todo.isCompleted) { _, done in done }
            .accessibilityValue(todo.isCompleted ? Text("완료됨") : Text(""))
            if canRemove {
                Button {
                    didChangeTodos = true
                    onRemoveBundleTodo(todo.id)
                } label: {
                    Image(systemName: "minus.circle")
                        .foregroundStyle(Color(.tertiaryLabel))
                        .frame(width: 32, height: Self.bundleRowHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("묶음에서 빼기"))
            }
        }
    }

    /// 「＋ 할 일 추가」 — 누르면 그날 할 일 목록과 새 할 일 칸이 펼쳐진다
    private var bundleAddToggle: some View {
        Button {
            expandedTime = nil
            if !showsBundleAdd { onRequestBundleAddables() }
            withAnimation(.easeOut(duration: 0.18)) {
                showsBundleAdd.toggle()
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus")
                Text("할 일 추가")
                Spacer(minLength: 0)
                Image(systemName: showsBundleAdd ? "chevron.up" : "chevron.down")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(.tertiaryLabel))
            }
            .font(.subheadline)
            .foregroundStyle(accent)
            .frame(height: Self.bundleRowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private func addableRow(_ todo: TodoBundleTodo) -> some View {
        Button {
            didChangeTodos = true
            if isBundle {
                onAddBundleTodo(todo.id)
            } else {
                onAddTodoToSingle(todo.id, pendingEdit)
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.circle")
                    .foregroundStyle(accent)
                Text(todo.title)
                    .font(.subheadline)
                    .foregroundStyle(todo.isCompleted ? Color(.secondaryLabel) : Color(.label))
                    .strikethrough(todo.isCompleted, color: Color(.secondaryLabel))
                    .lineLimit(1)
                Spacer(minLength: 0)
            }
            .padding(.leading, 8)
            .frame(height: Self.bundleRowHeight)
            .contentShape(Rectangle())
            // 그날 다른 블록에 이미 넣은 할 일은 연하게 (고르기 창과 같은 0.45, 넣을 수는 있음)
            .opacity(bundleAddablePlacedIds.contains(todo.id) ? 0.45 : 1)
        }
        .buttonStyle(.plain)
    }

    /// 새 할 일 만들어 바로 넣기
    private var newBundleTodoRow: some View {
        HStack(spacing: 8) {
            TextField("새 할 일", text: $newBundleTodoTitle)
                .font(.subheadline)
                .submitLabel(.done)
                .onSubmit(submitNewBundleTodo)
            if !newBundleTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button("추가", action: submitNewBundleTodo)
                    .font(.subheadline)
                    .buttonStyle(.borderless)
                    .tint(accent)
            }
        }
        .padding(.leading, 8)
        .frame(height: Self.bundleRowHeight)
    }

    private func submitNewBundleTodo() {
        let trimmed = newBundleTodoTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        newBundleTodoTitle = ""
        didChangeTodos = true
        if isBundle {
            onAddNewBundleTodo(trimmed)
        } else {
            onAddNewTodoToSingle(trimmed, pendingEdit)
        }
    }

    // MARK: - 메모 (할 일 메모 = 투두 탭·노션과 같음)

    private var memoField: some View {
        TextField("메모 추가", text: $memo, axis: .vertical)
            .lineLimit(2...6)
            .font(.subheadline)
            .focused($isMemoFocused)
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .onChange(of: isMemoFocused) { _, focused in
                if focused { expandedTime = nil }
            }
            .task {
                guard focusesMemo else { return }
                // 팝업이 뜨는 애니메이션이 끝난 뒤 포커스해야 키보드가 안정적으로 뜬다
                try? await Task.sleep(for: .milliseconds(250))
                isMemoFocused = true
            }
    }

    // MARK: - 카테고리

    private var selectedCategory: Category? {
        categories.first { $0.id == categoryId }
    }

    private var categoryRow: some View {
        HStack {
            Text("카테고리")
            Spacer()
            Menu {
                Picker("카테고리", selection: $categoryId) {
                    Label("미분류", systemImage: "tag.slash")
                        .tag(String?.none)
                    ForEach(categories) { category in
                        Label(category.name, systemImage: CategoryIconName.resolved(category.icon))
                            .tag(Optional(category.id))
                    }
                }
            } label: {
                // 칩: 색 점 + 이름 (시각 알약과 같은 모양)
                HStack(spacing: 6) {
                    if let selectedCategory {
                        Circle()
                            .fill(Color(hex: selectedCategory.colorHex))
                            .frame(width: 8, height: 8)
                        Text(selectedCategory.name)
                            .lineLimit(1)
                    } else {
                        Text("미분류")
                            .foregroundStyle(Color(.secondaryLabel))
                    }
                }
                .foregroundStyle(Color(.label))
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(Color(.tertiarySystemFill), in: Capsule())
            }
        }
    }
}
