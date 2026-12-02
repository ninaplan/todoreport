import SwiftUI

/// 블록을 눌렀을 때 뜨는 팝업 (B안).
/// 위: ✕ · 할 일 이름(바로 고치기) · ✓ / 시작·종료 줄: [종 | 시각] 알약, 시각을 누르면 아래에 휠
/// / 카테고리 칩 / 메모 (여러 줄) / 삭제 (블록만 또는 할 일까지)
/// 이름·카테고리·메모는 할 일 자체를 바꾼다 → 투두 탭·노션에도 반영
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
    let onClose: () -> Void
    /// 오늘 블록이면 시각 휠 옆 「지금」·측정 버튼을 보여 준다
    var isToday: Bool = false
    /// 집중 측정 상태 (팝업이 열려 있는 동안에도 바뀌면 따라간다)
    var focus: TimeBlockFocusState = .none
    var onToggleFocus: () -> Void = {}
    /// ■ 측정만 끝내기 (완료 아님)
    var onEndFocus: () -> Void = {}
    /// 이 블록의 측정 기록 (열려 있는 동안에도 바뀌면 따라간다)
    var sessions: [FocusSession] = []
    /// 기록 고치기 · 지우기 · 추가. 고치기·추가가 실패하면 보여 줄 문장을 돌려준다
    var onUpdateSession: (String, Date, Date?) -> String? = { _, _, _ in nil }
    var onDeleteSession: (String) -> Void = { _ in }
    var onAddSession: (Date, Date) -> String? = { _, _ in nil }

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
    /// 측정 기록 목록 펼침
    @State private var showsSessions = false
    /// 고치는 중인 기록 id (새 기록이면 `Self.newSessionId`)
    @State private var editingSessionId: String?
    @State private var sessionStart: Date = .now
    @State private var sessionEnd: Date = .now
    @State private var sessionError: String?

    private static let newSessionId = "new"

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
        onClose: @escaping () -> Void,
        isToday: Bool = false,
        focus: TimeBlockFocusState = .none,
        onToggleFocus: @escaping () -> Void = {},
        onEndFocus: @escaping () -> Void = {},
        sessions: [FocusSession] = [],
        onUpdateSession: @escaping (String, Date, Date?) -> String? = { _, _, _ in nil },
        onDeleteSession: @escaping (String) -> Void = { _ in },
        onAddSession: @escaping (Date, Date) -> String? = { _, _ in nil }
    ) {
        self.entry = entry
        self.dayRange = dayRange
        self.categories = categories
        self.focusesMemo = focusesMemo
        self.onSave = onSave
        self.onDelete = onDelete
        self.onDeleteTodo = onDeleteTodo
        self.onClose = onClose
        self.isToday = isToday
        self.focus = focus
        self.onToggleFocus = onToggleFocus
        self.onEndFocus = onEndFocus
        self.sessions = sessions
        self.onUpdateSession = onUpdateSession
        self.onDeleteSession = onDeleteSession
        self.onAddSession = onAddSession
        _start = State(initialValue: TimeBlockLayout.date(day: entry.block.day, minute: entry.block.startMinute))
        _end = State(initialValue: TimeBlockLayout.date(day: entry.block.day, minute: entry.block.endMinute))
        _startAlarm = State(initialValue: entry.block.alarmEnabled)
        _endAlarm = State(initialValue: entry.block.endAlarmEnabled)
        _title = State(initialValue: entry.title)
        _categoryId = State(initialValue: entry.categoryId)
        _memo = State(initialValue: entry.memo ?? "")
    }

    private var startMinute: Int { dayRange.pageMinute(of: start) }
    private var endMinute: Int { dayRange.pageEndMinute(of: end, start: startMinute) }

    /// 날짜 부분은 무시하고 시각만 비교 (종료 01:00이 다음 날일 수 있음)
    private var isTimeValid: Bool { endMinute > startMinute }
    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var trimmedMemo: String { memo.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var isValid: Bool { isTimeValid && !trimmedTitle.isEmpty }
    private var accent: Color { AppTheme.shared.accent }

    /// 처음 연 값과 달라졌는지 → 저장 ✓를 진하게
    private var hasChanges: Bool {
        startMinute != entry.block.startMinute
            || endMinute != entry.block.endMinute
            || startAlarm != entry.block.alarmEnabled
            || endAlarm != entry.block.endAlarmEnabled
            || trimmedTitle != entry.title
            || categoryId != entry.categoryId
            || trimmedMemo != (entry.memo ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool { isValid && hasChanges }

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
                    timePillsRow
                    if let field = expandedTime {
                        wheelRow(field: field)
                            .transition(.opacity)
                    }
                    if !isTimeValid {
                        Text("끝나는 시각은 시작 시각보다 늦어야 해요.")
                            .font(.footnote)
                            .foregroundStyle(Color(.systemRed))
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    focusSection
                    Divider()
                    categoryChips
                    memoField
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
            TextField("할 일 이름", text: $title, axis: .vertical)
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

    // MARK: - 시각 (알약 두 개 + 알림 칩)

    /// [시작 오후 1:00] – [끝 오후 2:00], 각 알약 밑 가운데에 🔔 알림 칩
    private var timePillsRow: some View {
        HStack(alignment: .top, spacing: 8) {
            timeColumn(field: .start, time: start, alarm: $startAlarm)
            Text(verbatim: "–")
                .foregroundStyle(Color(.tertiaryLabel))
                .frame(height: 40)
            timeColumn(field: .end, time: end, alarm: $endAlarm)
        }
    }

    private func timeColumn(field: TimeField, time: Date, alarm: Binding<Bool>) -> some View {
        let isExpanded = expandedTime == field
        let timeText = time.formatted(date: .omitted, time: .shortened)
        return VStack(spacing: 6) {
            Button {
                isMemoFocused = false
                withAnimation(.easeInOut(duration: 0.2)) {
                    expandedTime = isExpanded ? nil : field
                }
            } label: {
                Group {
                    if field == .start {
                        Text("시작 \(timeText)")
                    } else {
                        Text("끝 \(timeText)")
                    }
                }
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Color(.label))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .frame(height: 40)
                .background(
                    isExpanded ? Color(.secondarySystemGroupedBackground) : Color(.tertiarySystemFill),
                    in: Capsule()
                )
                .overlay {
                    Capsule().strokeBorder(isExpanded ? Color(.label) : .clear, lineWidth: 2)
                }
                .contentShape(Capsule())
            }
            .buttonStyle(.plain)

            alarmChip(field: field, isOn: alarm)
        }
        .frame(maxWidth: .infinity)
    }

    /// 🔔 켜짐 / 🔕 꺼짐 (꺼지면 회색 글자 + 테두리만)
    private func alarmChip(field: TimeField, isOn: Binding<Bool>) -> some View {
        let on = isOn.wrappedValue
        return Button {
            isOn.wrappedValue.toggle()
        } label: {
            HStack(spacing: 4) {
                Text(verbatim: on ? "🔔" : "🔕")
                Group {
                    if field == .start {
                        Text("시작 알림")
                    } else {
                        Text("종료 알림")
                    }
                }
                .foregroundStyle(on ? Color(.label) : Color(.tertiaryLabel))
            }
            .font(.caption.weight(on ? .semibold : .regular))
            .padding(.horizontal, 10)
            .frame(height: 28)
            .background(on ? Color(.tertiarySystemFill) : .clear, in: Capsule())
            .overlay {
                Capsule().strokeBorder(on ? .clear : Color(.separator), lineWidth: 1)
            }
            .contentShape(Capsule())
            .animation(.easeOut(duration: 0.15), value: on)
        }
        .buttonStyle(.plain)
        .accessibilityValue(on ? Text("켜짐") : Text("꺼짐"))
    }

    /// 알약을 탭하면 열리는 휠 + 큰 「지금」 버튼 (오늘 블록만).
    /// 휠 폭을 정해 둬야 「지금」이 밀려 잘리지 않는다. 높이는 자르지 않는다(자르면 숨은 윗부분이 터치를 가로챔)
    private func wheelRow(field: TimeField) -> some View {
        let selection = field == .start ? $start : $end
        return HStack(spacing: 12) {
            DatePicker(
                field == .start ? "시작" : "종료",
                selection: selection,
                displayedComponents: .hourAndMinute
            )
            .labelsHidden()
            .datePickerStyle(.wheel)
            .frame(width: isToday ? 200 : 260)
            .clipped()
            if isToday {
                Spacer(minLength: 0)
                Button {
                    selection.wrappedValue = Self.nowToMinute()
                } label: {
                    VStack(spacing: 2) {
                        Text("지금")
                            .font(.headline)
                        Group {
                            if field == .start {
                                Text("지금 시작")
                            } else {
                                Text("지금 끝")
                            }
                        }
                        .font(.caption2)
                        .opacity(0.85)
                    }
                    .foregroundStyle(Color(.systemBackground))
                    .frame(width: 76, height: 64)
                    .background(Color(.label), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 4)
        .background(Color(.tertiarySystemFill).opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }

    private static func nowToMinute() -> Date {
        let now = Date.now
        return Calendar.current.dateInterval(of: .minute, for: now)?.start ?? now
    }

    // MARK: - 집중 측정

    /// 오늘 블록이거나 잰 기록이 있을 때만: 「집중 측정 · 흐르는 시간」 + ⏸/▶ · ■ 측정만 끝내기 + 측정 기록
    @ViewBuilder
    private var focusSection: some View {
        if focus.showsButton || focus.hasRecord || !sessions.isEmpty {
            Divider()
            HStack {
                Text("집중 측정")
                    .font(.subheadline.weight(.semibold))
                Spacer()
                focusTimeText
            }
            if focus.showsButton {
                HStack(spacing: 8) {
                    focusActionButton(title: focusPrimaryTitle, action: onToggleFocus)
                    if focus.isRunning || focus.isPaused {
                        focusActionButton(title: "■ 측정만 끝내기", action: onEndFocus)
                    }
                }
            }
            sessionsList
        }
    }

    private func focusActionButton(title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color(.label))
                .frame(maxWidth: .infinity)
                .frame(height: 42)
                .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var focusTimeText: some View {
        if let reference = focus.timerReferenceDate {
            HStack(spacing: 6) {
                Circle()
                    .fill(accent)
                    .frame(width: 7, height: 7)
                Text(timerInterval: reference...Date.distantFuture, countsDown: false)
                    .font(.title3.weight(.semibold))
                    .monospacedDigit()
            }
        } else if focus.hasRecord {
            Text(verbatim: (focus.isPaused ? "⏸ " : "") + TimeBlockFocusState.clockText(seconds: focus.finishedSeconds))
                .font(.title3.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Color(.secondaryLabel))
        } else {
            Text(verbatim: "–")
                .foregroundStyle(Color(.tertiaryLabel))
        }
    }

    // MARK: - 측정 기록 (탭 = 고치기, 직접 추가)

    @ViewBuilder
    private var sessionsList: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showsSessions.toggle()
                    if !showsSessions { closeSessionEditor() }
                }
            } label: {
                HStack {
                    Text("측정 기록 \(sessions.count)개")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color(.secondaryLabel))
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(.tertiaryLabel))
                        .rotationEffect(.degrees(showsSessions ? 180 : 0))
                }
                .padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if showsSessions {
                VStack(spacing: 0) {
                    ForEach(sessions) { session in
                        sessionRow(session)
                        if editingSessionId == session.id {
                            sessionEditor(isRunning: session.isRunning, isNew: false)
                        }
                        Divider().padding(.leading, 12)
                    }
                    if editingSessionId == Self.newSessionId {
                        sessionEditor(isRunning: false, isNew: true)
                    } else {
                        Button(action: beginAddSession) {
                            Text("+ 기록 직접 추가")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(Color(.label))
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .background(Color(.tertiarySystemFill).opacity(0.6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .transition(.opacity)
            }
        }
    }

    private func sessionRow(_ session: FocusSession) -> some View {
        Button {
            beginEditSession(session)
        } label: {
            HStack(spacing: 8) {
                Group {
                    if session.isRunning {
                        Text("\(Self.timeText(session.startedAt)) – 재는 중")
                    } else {
                        Text(verbatim: "\(Self.timeText(session.startedAt)) – \(Self.timeText(session.endedAt ?? session.startedAt))")
                    }
                }
                .font(.subheadline)
                .monospacedDigit()
                .foregroundStyle(Color(.label))
                Spacer()
                Text(Self.minutesText(session.seconds()))
                    .font(.subheadline)
                    .foregroundStyle(Color(.secondaryLabel))
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(.tertiaryLabel))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// 기록 아래에 펼치는 시각 고치기 (재는 중이면 시작만)
    private func sessionEditor(isRunning: Bool, isNew: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("시작")
                Spacer()
                DatePicker("시작", selection: $sessionStart, displayedComponents: .hourAndMinute)
                    .labelsHidden()
            }
            if !isRunning {
                HStack {
                    Text("끝")
                    Spacer()
                    DatePicker("끝", selection: $sessionEnd, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                }
            }
            if let sessionError {
                Text(sessionError)
                    .font(.footnote)
                    .foregroundStyle(Color(.systemRed))
            }
            HStack(spacing: 8) {
                if isNew {
                    sessionEditorButton("취소", role: nil) { closeSessionEditor() }
                } else if let id = editingSessionId {
                    sessionEditorButton("삭제", role: .destructive) {
                        onDeleteSession(id)
                        closeSessionEditor()
                    }
                }
                sessionEditorButton(isNew ? "추가" : "저장", role: nil, isProminent: true) {
                    saveSessionEdit(isNew: isNew, isRunning: isRunning)
                }
            }
        }
        .font(.subheadline)
        .padding(12)
    }

    private func sessionEditorButton(
        _ title: LocalizedStringKey,
        role: ButtonRole?,
        isProminent: Bool = false,
        action: @escaping () -> Void
    ) -> some View {
        Button(role: role, action: action) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(
                    role == .destructive ? Color(.systemRed)
                        : (isProminent ? Color(.systemBackground) : Color(.label))
                )
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(
                    isProminent ? Color(.label) : Color(.tertiarySystemFill),
                    in: RoundedRectangle(cornerRadius: 10, style: .continuous)
                )
                .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private func beginEditSession(_ session: FocusSession) {
        if editingSessionId == session.id {
            closeSessionEditor()
            return
        }
        sessionStart = session.startedAt
        sessionEnd = session.endedAt ?? .now
        sessionError = nil
        editingSessionId = session.id
    }

    /// 새 기록 기본값: 끝 = 지금과 블록 끝 중 이른 것, 시작 = 그 30분 전
    private func beginAddSession() {
        let blockEnd = TimeBlockLayout.date(day: entry.block.day, minute: entry.block.endMinute)
        let end = Self.nowToMinute() < blockEnd ? Self.nowToMinute() : blockEnd
        sessionEnd = end
        sessionStart = end.addingTimeInterval(-30 * 60)
        sessionError = nil
        editingSessionId = Self.newSessionId
    }

    private func saveSessionEdit(isNew: Bool, isRunning: Bool) {
        let error: String?
        if isNew {
            error = onAddSession(sessionStart, sessionEnd)
        } else if let id = editingSessionId {
            error = onUpdateSession(id, sessionStart, isRunning ? nil : sessionEnd)
        } else {
            error = nil
        }
        if let error {
            sessionError = error
        } else {
            closeSessionEditor()
        }
    }

    private func closeSessionEditor() {
        editingSessionId = nil
        sessionError = nil
    }

    private static func timeText(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    private static func minutesText(_ seconds: TimeInterval) -> String {
        Duration.seconds(max(Int(seconds / 60), 0) * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    private var focusPrimaryTitle: LocalizedStringKey {
        if focus.isRunning { return entry.isCompleted ? "■ 측정 끝내기" : "⏸ 멈춤" }
        if focus.isPaused { return "▶ 이어서" }
        return "▶ 측정 시작"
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
        .confirmationDialog("무엇을 삭제할까요?", isPresented: $showDeleteOptions, titleVisibility: .visible) {
            Button("블록만 삭제", role: .destructive) { onDelete() }
            if entry.recurrenceId != nil {
                Button("이 할 일만 삭제", role: .destructive) { onDeleteTodo(.single) }
                Button("이후 반복 모두 삭제", role: .destructive) { onDeleteTodo(.allFuture) }
            } else {
                Button("할 일까지 삭제", role: .destructive) { onDeleteTodo(.single) }
            }
            Button("취소", role: .cancel) {}
        } message: {
            Text("할 일을 삭제하면 투두 탭과 노션에서도 지워져요.")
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

    /// 카테고리 칩 (가로로 넘기기). 고른 칩은 카테고리 색으로 칠한다, 미분류는 맨 뒤
    private var categoryChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(categories) { category in
                    categoryChip(
                        name: category.name,
                        colorHex: category.colorHex,
                        isSelected: categoryId == category.id
                    ) {
                        categoryId = category.id
                    }
                }
                categoryChip(name: String(localized: "미분류"), colorHex: nil, isSelected: categoryId == nil) {
                    categoryId = nil
                }
            }
            .padding(.vertical, 1)
        }
        .scrollBounceBehavior(.basedOnSize, axes: .horizontal)
        .onTapGesture {
            if expandedTime != nil { expandedTime = nil }
        }
    }

    private func categoryChip(
        name: String,
        colorHex: String?,
        isSelected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        let fill: Color = if isSelected, let colorHex {
            Color(hex: colorHex)
        } else if isSelected {
            Color(.systemGray3)
        } else {
            Color(.tertiarySystemFill)
        }
        return Button(action: action) {
            Text(name)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? fill.readableForeground : Color(.label))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(height: 32)
                .background(fill, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
