import SwiftUI

/// 타임라인 블록 카드. 높이는 시간에 비례(기본 1시간 = 66pt, 핀치로 바뀜).
/// - 높이가 넉넉하면 제목 아래 할 일 메모(길면 …, 없으면 「+ 메모 추가」). 누르면 팝업의 메모 칸으로 (입구만)
/// - 평소: 흰 카드(카테고리 색상 보기 켜면 연한 카테고리 색) + 완료 체크 원 + 오른쪽 시작 시각
/// - 진행 중: 진한 카테고리 색(없거나 색상 보기 끄면 포인트 컬러) 그라데이션 + 「진행 중 · N분 남음」
/// - 완료 = 연한 글자 + 줄긋기, 지남·미완료 = 연한 글자
/// - 묶음 블록: 제목 옆 「2/5」, 높이가 넉넉하면 메모 자리에 할 일 체크 목록 (들어가는 만큼, 나머지는 「외 N개」)
struct TimeBlockCardView: View {
    let entry: TimeBlockEntry
    let status: TimeBlockStatus
    let displayStartMinute: Int
    let displayEndMinute: Int
    var now: Date = .now
    /// 메뉴 「카테고리 색상 보기」를 끄면 false → 흰 카드, 진행 중은 포인트 컬러
    var usesCategoryColor: Bool = true
    /// 길게 눌러 이동 중 (떠오른 모양)
    var isMoving: Bool = false
    /// false면 예시 화면용 (탭·스와이프·길이 조절 없음)
    var isInteractive: Bool = true
    var onTap: () -> Void = {}
    /// 체크 원 탭 → 완료/완료 취소
    var onToggleComplete: () -> Void = {}
    var onResizeChanged: (CGFloat) -> Void = { _ in }
    var onResizeEnded: () -> Void = {}
    var onMoveBegan: () -> Void = {}
    var onMoveChanged: (CGFloat) -> Void = { _ in }
    var onMoveEnded: () -> Void = {}
    /// 1분 = 몇 pt (확대·축소)
    var pointsPerMinute: CGFloat = TimeBlockLayout.pointsPerMinute
    /// 메모·「+ 메모 추가」 탭 → 팝업을 메모 칸에 커서를 둔 채로 연다
    var onOpenMemo: () -> Void = {}
    /// 묶음 블록 안 할 일 체크 (할 일 id)
    var onToggleBundleTodo: (String) -> Void = { _ in }

    @State private var completeFeedbackTrigger = 0
    @State private var moveFeedbackTrigger = 0
    @State private var isMoveGestureActive = false
    /// 모서리 손잡이를 끄는 중. 끝 신호(onEnded) 없이 취소돼도(예: 두 손가락 핀치) 자동으로 false가 된다
    @GestureState private var isResizeGestureActive = false
    /// 지금 고른 모양에 메모가 보이는지 (보이면 위쪽 정렬)
    @State private var isMemoShown = false

    private static let cornerRadius: CGFloat = 12
    private static let moveLongPressDuration: Double = 0.3

    // MARK: - 색

    private var categoryColor: Color? {
        guard usesCategoryColor else { return nil }
        return entry.categoryColorHex.map { Color(hex: $0) }
    }

    private var isCurrent: Bool { status == .current }

    /// 진행 중 카드 색
    private var highlightColor: Color {
        categoryColor ?? AppTheme.shared.accent
    }

    private var foreground: Color {
        if isCurrent { return highlightColor.readableForeground }
        switch status {
        case .completed, .missed: return Color(.secondaryLabel)
        case .planned, .current: return Color(.label)
        }
    }

    private var secondaryForeground: Color {
        isCurrent ? highlightColor.readableForeground.opacity(0.85) : Color(.secondaryLabel)
    }

    // MARK: - 크기·시간

    private var durationMinutes: Int {
        max(displayEndMinute - displayStartMinute, 1)
    }

    /// 이어지는 블록끼리 붙어 보이지 않게 위아래 0.5pt씩 줄여 사이에 1pt 틈을 둔다 (시각 계산은 그대로)
    /// 최소 높이(2pt)도 틈을 넘지 않게 → 많이 줄여도 블록 사이 1pt 틈이 남는다
    private var height: CGFloat {
        max(CGFloat(durationMinutes) * pointsPerMinute - TimeBlockLayout.blockGap, 2)
    }

    /// 체크 원 크기: 보통 모양 20, 작은 모양 14, 아주 작은 모양 12 (작은 블록에서 제목이 잘리지 않게)
    /// 제안 블록 카드(`TimeBlockSuggestionCardView`)도 같은 값을 쓴다 → 바꾸면 같이 바꿀 것
    private static let normalCheckSide: CGFloat = 20
    private static let compactCheckSide: CGFloat = 14
    private static let tinyCheckSide: CGFloat = 12
    /// 체크 원을 누르는 칸의 최소 높이 (아주 작은 모양에서도 누르기 쉽게)
    private static let minCheckTapHeight: CGFloat = 22

    /// 제목 줄 크기: 보통(subheadline) / 작은(caption) / 아주 작은(caption2)
    private enum TitleSize {
        case normal, compact, tiny
    }
    /// 둘째 줄을 제목 글자와 맞추는 들여쓰기 = 체크 원 칸(side + 8) - 왼쪽 당김(4) + 간격(6)
    private static let detailLeadingInset: CGFloat = normalCheckSide + 10
    /// 메모 블록의 위 여백 (위쪽 정렬이라 조금 넉넉하게)
    private static let memoTopPadding: CGFloat = 12

    private var memoText: String? {
        guard let memo = entry.memo?.trimmingCharacters(in: .whitespacesAndNewlines), !memo.isEmpty else { return nil }
        return memo
    }

    private var startText: String {
        TimeBlockLayout.date(day: entry.block.day, minute: displayStartMinute)
            .formatted(date: .omitted, time: .shortened)
    }

    private var endText: String {
        TimeBlockLayout.date(day: entry.block.day, minute: displayEndMinute)
            .formatted(date: .omitted, time: .shortened)
    }

    private var durationText: String {
        Duration.seconds(durationMinutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    /// 진행 중이면 남은 시간 (예: 50분)
    private var remainingDuration: String? {
        guard isCurrent else { return nil }
        let end = TimeBlockLayout.date(day: entry.block.day, minute: displayEndMinute)
        let minutes = max(Int(ceil(end.timeIntervalSince(now) / 60)), 1)
        return Duration.seconds(minutes * 60)
            .formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }

    private var remainingText: String? {
        guard let remainingDuration else { return nil }
        return String(localized: "진행 중 · \(remainingDuration) 남음")
    }

    // MARK: - Body

    var body: some View {
        card
        .frame(height: height)
        // 옮길 때 떠오른 모양은 가로로만 (세로로 커지면 위아래 블록 틈을 덮는다)
        .scaleEffect(x: isMoving ? 1.02 : 1, y: 1)
        .shadow(color: .black.opacity(isMoving ? 0.18 : 0), radius: isMoving ? 8 : 0, y: isMoving ? 3 : 0)
        .animation(.easeOut(duration: 0.15), value: isMoving)
        .sensoryFeedback(.success, trigger: completeFeedbackTrigger)
        .sensoryFeedback(.impact(weight: .medium), trigger: moveFeedbackTrigger)
    }

    /// 보여 줄 모양은 숫자 기준 없이, 위에서부터 **실제로 들어가는 첫 번째**를 고른다 (ViewThatFits).
    /// → 폰 크기·확대 축소·글자 크기 설정이 달라도 잘리지 않는다. (예전엔 54pt·40pt·15pt 같은 숫자 기준이 실제 글자 높이와 어긋나 잘렸다)
    /// 1. 제목 + 길이 줄 + 메모(3 → 2 → 1줄)  2. 제목 + 길이 줄  3. 제목(보통)  4. 제목(작은 모양)  5. 제목(아주 작은 모양)  6. 색만
    private var card: some View {
        ViewThatFits(in: .vertical) {
            if let bundle = entry.bundle {
                // 할 일이 모두 들어가면 전부, 아니면 앞에서부터 3 → 2 → 1줄 + 「외 N개」
                bundleListLayout(bundle, maxRows: bundle.todos.count)
                if bundle.todos.count > 3 { bundleListLayout(bundle, maxRows: 3) }
                if bundle.todos.count > 2 { bundleListLayout(bundle, maxRows: 2) }
                if bundle.todos.count > 1 { bundleListLayout(bundle, maxRows: 1) }
            } else if memoText != nil {
                memoLayout(lineLimit: 3)
                memoLayout(lineLimit: 2)
                memoLayout(lineLimit: 1)
            } else if isInteractive {
                memoLayout(lineLimit: 1)
            }
            detailLayout(verticalPadding: 8)
            detailLayout(verticalPadding: 6)
            titleLayout(size: .normal, verticalPadding: 8)
            titleLayout(size: .normal, verticalPadding: 4)
            titleLayout(size: .compact, verticalPadding: 2)
            titleLayout(size: .compact, verticalPadding: 0)
            titleLayout(size: .tiny, verticalPadding: 0)
            // 아주 작은 글씨 한 줄도 안 들어가면 색만 (아무것도 안 들어가면 마지막 것을 쓴다)
            Color.clear
        }
        // 메모가 보이면 위쪽 정렬(제목이 레일의 시작 점·시작 시각 가까이), 아니면 세로 가운데.
        // 고른 모양이 알려 주면 부드럽게 옮긴다 (메모가 들어갈 만큼 커진 순간엔 내용이 블록을 거의 채워 위치 차이가 작다)
        .onPreferenceChange(TimeBlockCardMemoShownKey.self) { shown in
            guard shown != isMemoShown else { return }
            withAnimation(.easeInOut(duration: 0.25)) {
                isMemoShown = shown
            }
        }
        // minHeight 0: 내용이 카드보다 커도 카드(배경)가 블록 높이를 넘지 않게 → 위아래 틈을 덮지 않는다.
        // (최소값을 안 주면 내용 크기만큼 커져서 위아래로 삐져나왔다)
        .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: isMemoShown ? .topLeading : .leading)
        .clipped()
        .background { cardBackground }
        .overlay(alignment: .bottomTrailing) {
            // 너무 작으면 손잡이 숨김
            if isInteractive, height >= 20 {
                resizeHandle
            }
        }
        .contentShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
        .onTapGesture {
            guard isInteractive else { return }
            onTap()
        }
        // SwiftUI DragGesture·LongPressGesture는 블록 위에서 세로 스크롤을 막는다 →
        // 완료는 체크 원, 이동은 UIKit 길게 누르기로.
        .gesture(moveGesture)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(named: status == .completed ? String(localized: "완료 취소") : String(localized: "완료로 표시")) {
            onToggleComplete()
        }
        .accessibilityAction(named: String(localized: "메모 고치기")) {
            openMemo()
        }
    }

    @ViewBuilder
    private var cardBackground: some View {
        let shape = RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
        if isCurrent {
            shape.fill(
                LinearGradient(
                    colors: [highlightColor.mix(with: .white, by: 0.35), highlightColor],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
        } else {
            shape
                .fill(Color(.secondarySystemGroupedBackground))
                .overlay {
                    if let categoryColor {
                        shape.fill(categoryColor.opacity(0.16))
                    }
                }
                .shadow(color: .black.opacity(0.06), radius: 3, y: 1)
        }
    }

    // MARK: - 모양

    /// 1. 제목 + 길이 줄 + 메모 (메모가 없으면 「+ 메모 추가」)
    private func memoLayout(lineLimit: Int) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            headerRow(size: .normal)
            // 길이 줄과 메모 줄 사이 8pt (4pt는 붙어 보였음)
            VStack(alignment: .leading, spacing: 8) {
                durationRow
                memoArea(lineLimit: lineLimit)
            }
            .padding(.leading, Self.detailLeadingInset)
        }
        .padding(.horizontal, 10)
        .padding(.top, Self.memoTopPadding)
        .padding(.bottom, 8)
        .preference(key: TimeBlockCardMemoShownKey.self, value: true)
    }

    /// 묶음 블록: 제목 + 길이 줄 + 할 일 체크 목록 (앞에서부터 maxRows줄, 나머지는 「외 N개」)
    private func bundleListLayout(_ bundle: TodoBundleInfo, maxRows: Int) -> some View {
        let shown = Array(bundle.todos.prefix(maxRows))
        let hiddenCount = bundle.todos.count - shown.count
        return VStack(alignment: .leading, spacing: 4) {
            headerRow(size: .normal)
            VStack(alignment: .leading, spacing: 6) {
                durationRow
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(shown) { bundleTodoRow($0) }
                    if hiddenCount > 0 {
                        Text("외 \(hiddenCount)개")
                            .font(.caption)
                            .foregroundStyle(secondaryForeground)
                    }
                }
            }
            .padding(.leading, Self.detailLeadingInset)
        }
        .padding(.horizontal, 10)
        .padding(.top, Self.memoTopPadding)
        .padding(.bottom, 8)
        // 메모와 같이 위쪽 정렬
        .preference(key: TimeBlockCardMemoShownKey.self, value: true)
    }

    /// 묶음 안 할 일 한 줄. 원·글자를 누르면 그 할 일만 완료/취소 (블록 탭과 따로)
    private func bundleTodoRow(_ todo: TodoBundleTodo) -> some View {
        let tint: Color = isCurrent ? foreground : (categoryColor ?? AppTheme.shared.accent)
        return Button {
            guard isInteractive else { return }
            completeFeedbackTrigger += 1
            onToggleBundleTodo(todo.id)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(todo.isCompleted ? tint.opacity(0.55) : (isCurrent ? foreground.opacity(0.8) : Color(.tertiaryLabel)))
                Text(todo.title)
                    .font(.footnote)
                    .foregroundStyle(todo.isCompleted ? secondaryForeground : foreground)
                    .strikethrough(todo.isCompleted, color: secondaryForeground)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 20, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// 2. 제목 + 길이 줄 (진행 중이면 남은 시간)
    private func detailLayout(verticalPadding: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            headerRow(size: .normal)
            durationRow
                .padding(.leading, Self.detailLeadingInset)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, verticalPadding)
    }

    /// 3·4·5. 제목 한 줄 (작은 모양일수록 작은 글씨·작은 체크 원)
    private func titleLayout(size: TitleSize, verticalPadding: CGFloat) -> some View {
        headerRow(size: size)
            .padding(.horizontal, 10)
            .padding(.vertical, verticalPadding)
    }

    /// 체크 원 · 제목 · 시작 시각. 시작 시각은 항상 보이고(니나 결정), 제목은 넘치면 「…」
    private func headerRow(size: TitleSize) -> some View {
        HStack(spacing: 6) {
            completionButton(side: checkSide(for: size))
            titleText
                .font(titleFont(for: size))
                .strikethrough(status == .completed, color: foreground)
                .foregroundStyle(foreground)
            if let progress = entry.bundle?.progressText {
                Text(verbatim: progress)
                    .font(size == .tiny ? .caption2 : .caption)
                    .monospacedDigit()
                    .foregroundStyle(secondaryForeground)
                    .fixedSize()
            }
            Spacer(minLength: 4)
            Text(startText)
                .font(size == .tiny ? .caption2 : .caption)
                .monospacedDigit()
                .foregroundStyle(secondaryForeground)
                .lineLimit(1)
                .fixedSize()
        }
    }

    /// 묶음은 기본 이름이 길어도 「외 N개」가 보이게
    @ViewBuilder
    private var titleText: some View {
        if let bundle = entry.bundle {
            TodoBundleTitleText(bundle: bundle)
        } else {
            Text(entry.title)
                .lineLimit(1)
        }
    }

    private func checkSide(for size: TitleSize) -> CGFloat {
        switch size {
        case .normal: Self.normalCheckSide
        case .compact: Self.compactCheckSide
        case .tiny: Self.tinyCheckSide
        }
    }

    private func titleFont(for size: TitleSize) -> Font {
        switch size {
        case .normal: .subheadline.weight(.semibold)
        case .compact: .caption.weight(.semibold)
        case .tiny: .caption2.weight(.semibold)
        }
    }

    /// 길이 줄. 진행 중이면 남은 시간 캡슐 + 전체 길이(남은 시간만으로는 블록 길이를 모름).
    /// 좁은 폰·큰 글씨에서 한 줄에 안 들어가면 「진행 중 · 50분 남음」 → 「50분 남음」 → 전체 길이 빼기
    @ViewBuilder
    private var durationRow: some View {
        if let remainingDuration {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 6) {
                    remainingCapsule(String(localized: "진행 중 · \(remainingDuration) 남음"))
                    durationLabel
                }
                HStack(spacing: 6) {
                    remainingCapsule(String(localized: "\(remainingDuration) 남음"))
                    durationLabel
                }
                remainingCapsule(String(localized: "\(remainingDuration) 남음"))
            }
        } else {
            durationLabel
        }
    }

    private func remainingCapsule(_ text: String) -> some View {
        Text(text)
            .font(.caption2.weight(.medium))
            .foregroundStyle(foreground)
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(foreground.opacity(0.2), in: Capsule())
            .fixedSize()
    }

    private var durationLabel: some View {
        Text(durationText)
            .font(.caption)
            .foregroundStyle(secondaryForeground)
            .lineLimit(1)
            .fixedSize()
    }


    /// 메모 부분은 따로 누르는 버튼 → 블록 탭(빈 팝업)과 달리 팝업의 메모 칸에 커서를 둔 채로 연다.
    /// 안쪽 Button이 탭을 먼저 받고, 바깥 onTapGesture는 나머지 영역에서만 동작한다.
    @ViewBuilder
    private func memoArea(lineLimit: Int) -> some View {
        if let memoText {
            Button(action: openMemo) {
                Text(memoText)
                    .font(.footnote)
                    .foregroundStyle(secondaryForeground)
                    .lineLimit(lineLimit)
                    .truncationMode(.tail)
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("메모: \(memoText)"))
            .accessibilityHint(Text("탭하면 메모를 고칠 수 있어요."))
        } else if isInteractive {
            Button(action: openMemo) {
                Label("메모 추가", systemImage: "plus")
                    .labelStyle(.titleAndIcon)
                    .font(.footnote)
                    .foregroundStyle(secondaryForeground.opacity(0.8))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func openMemo() {
        guard isInteractive else { return }
        onOpenMemo()
    }

    /// 완료 체크 원 (투두 탭과 같은 모양)
    private func completionButton(side: CGFloat) -> some View {
        let isDone = status == .completed
        let symbol = isDone ? "checkmark.circle.fill" : "circle"
        let tint: Color = isCurrent ? foreground : (categoryColor ?? AppTheme.shared.accent)
        return Button {
            guard isInteractive else { return }
            completeFeedbackTrigger += 1
            onToggleComplete()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: side - 2, weight: .regular))
                .foregroundStyle(isDone ? tint.opacity(0.55) : (isCurrent ? foreground : Color(.tertiaryLabel)))
                .frame(width: side + 8, height: max(side + 8, Self.minCheckTapHeight))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        // 누르는 칸(side + 8)은 그대로, 줄 높이는 원 크기만큼만 → 짧은 블록에서 두 줄·제목이 잘리지 않게
        .frame(height: side)
        .padding(.leading, -4)
        .accessibilityHidden(true)
    }

    /// 오른쪽 아래 모서리 손잡이 — 끌어서 끝 시각 조절 (스크롤보다 우선).
    /// 보이는 사선 표시는 작게, 잡는 영역은 넉넉하게.
    private var resizeHandle: some View {
        let gripColor = foreground.opacity(0.35)
        return Canvas { context, size in
            var path = Path()
            path.move(to: CGPoint(x: size.width, y: size.height * 0.25))
            path.addLine(to: CGPoint(x: size.width * 0.25, y: size.height))
            path.move(to: CGPoint(x: size.width, y: size.height * 0.65))
            path.addLine(to: CGPoint(x: size.width * 0.65, y: size.height))
            context.stroke(path, with: .color(gripColor), style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }
        .frame(width: 9, height: 9)
        .padding(.trailing, 5)
        .padding(.bottom, 4)
        .frame(width: 40, height: 26, alignment: .bottomTrailing)
        .contentShape(Rectangle())
        .highPriorityGesture(
            // 손잡이가 블록과 함께 움직이므로, 손잡이 기준 좌표를 쓰면 이동량이 흔들린다 → 화면 기준 좌표
            // 4pt였을 때 스크롤하다 스치기만 해도 크기가 바뀌어서 10pt로 (잡는 영역 크기는 그대로)
            DragGesture(minimumDistance: 10, coordinateSpace: .global)
                .updating($isResizeGestureActive) { _, active, _ in active = true }
                .onChanged { value in onResizeChanged(value.translation.height) }
                .onEnded { _ in onResizeEnded() }
        )
        // 취소돼서 onEnded가 안 오면 여기서 마무리 (정상 종료 뒤에는 뷰모델이 이미 비워 둬서 아무 일 없음)
        .onChange(of: isResizeGestureActive) { _, active in
            if !active { onResizeEnded() }
        }
        .accessibilityHidden(true)
    }

    // MARK: - 제스처

    /// 길게 누른 뒤 위아래로 끌면 이동 (시작 시각만 바뀌고 길이는 유지)
    private var moveGesture: TimeBlockLongPressDragGesture {
        TimeBlockLongPressDragGesture(
            minimumDuration: Self.moveLongPressDuration,
            isEnabled: isInteractive,
            onBegan: {
                isMoveGestureActive = true
                moveFeedbackTrigger += 1
                onMoveBegan()
            },
            onChanged: { translation in
                guard isMoveGestureActive else { return }
                onMoveChanged(translation)
            },
            onEnded: {
                guard isMoveGestureActive else { return }
                isMoveGestureActive = false
                onMoveEnded()
            }
        )
    }

    private var accessibilityText: String {
        var base = "\(entry.title), \(startText) – \(endText)"
        if let bundle = entry.bundle {
            base += ", " + String(localized: "묶음 블록 \(bundle.doneCount)/\(bundle.todos.count)")
        }
        if let memoText {
            base += ", \(memoText)"
        }
        switch status {
        case .planned:
            return base
        case .current:
            return "\(base), \(remainingText ?? "")"
        case .completed:
            return "\(base), \(String(localized: "완료됨"))"
        case .missed:
            return "\(base), \(String(localized: "지난 시간"))"
        }
    }
}
