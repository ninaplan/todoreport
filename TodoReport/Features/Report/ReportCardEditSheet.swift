import SwiftUI

/// 리포트 카드 순서 바꾸기·켜고 끄기 시트 (리포트 맨 아래 「편집」).
/// iOS 기본 순서 바꾸기는 손잡이가 오른쪽(≡)에 고정이라, 왼쪽 ≡ 손잡이 끌기는 직접 만든다.
struct ReportCardEditSheet: View {
    let period: ReportPeriod
    let onDone: () -> Void

    private var store: ReportCardLayoutStore { .shared }
    private var layout: ReportCardLayout { .layout(for: period) }

    /// 끄는 동안 바뀌는 순서 (손을 떼면 저장)
    @State private var workingOrder: [ReportCardID] = []
    @State private var draggingId: ReportCardID?
    @State private var dragStartIndex = 0
    @State private var dragOffset: CGFloat = 0
    /// 줄 높이를 고정해야 끌린 거리로 몇 칸 옮길지 계산할 수 있다 (글자 크기 따라 커짐)
    @ScaledMetric(relativeTo: .body) private var rowHeight: CGFloat = 52

    private static let rowsSpace = "reportCardEditRows"
    /// 🔒·≡ 칸 폭 (크기가 달라도 가운데 정렬해서 카드 이름 시작 위치를 맞춤)
    private static let iconColumnWidth: CGFloat = 24

    init(period: ReportPeriod, onDone: @escaping () -> Void) {
        self.period = period
        self.onDone = onDone
        _workingOrder = State(initialValue: ReportCardLayoutStore.shared.movableOrder(for: period))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("끌어서 순서를 바꾸고, 스위치로 켜고 끌 수 있어요")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)

                    VStack(spacing: 0) {
                        ForEach(layout.fixedTop, id: \.self) { id in
                            fixedRow(id, caption: "맨 위 고정")
                        }
                        VStack(spacing: 0) {
                            ForEach(workingOrder, id: \.self) { id in
                                movableRow(id)
                            }
                        }
                        .coordinateSpace(name: Self.rowsSpace)
                        ForEach(layout.fixedBottom, id: \.self) { id in
                            fixedRow(id, caption: "맨 아래 고정", showsDivider: false)
                        }
                    }
                    .background(Color(.secondarySystemGroupedBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    Button("기본 순서로 되돌리기") {
                        store.resetToDefault(for: period)
                        withAnimation(.snappy) { workingOrder = store.movableOrder(for: period) }
                    }
                    .font(.subheadline)
                    .disabled(store.isDefault(for: period))
                    .frame(maxWidth: .infinity)
                    .padding(.top, 8)
                }
                .padding(16)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollDisabled(draggingId != nil)
            .background(Color(.systemGroupedBackground))
            .navigationTitle(period == .weekly ? LocalizedStringKey("주간 카드 편집") : LocalizedStringKey("월간 카드 편집"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { onDone() }
                }
            }
            .sensoryFeedback(.selection, trigger: workingOrder)
        }
    }

    // MARK: - 줄

    private func fixedRow(_ id: ReportCardID, caption: LocalizedStringKey, showsDivider: Bool = true) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "lock.fill")
                .font(.footnote)
                .foregroundStyle(Color(.tertiaryLabel))
                .frame(width: Self.iconColumnWidth)
            Text(id.title)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(caption)
                .font(.footnote)
                .foregroundStyle(Color(.tertiaryLabel))
        }
        .padding(.horizontal, 14)
        .frame(height: rowHeight)
        .overlay(alignment: .bottom) { if showsDivider { rowDivider } }
        .accessibilityElement(children: .combine)
    }

    private func movableRow(_ id: ReportCardID) -> some View {
        let isOn = !store.isHidden(id, in: period)
        let isDragging = draggingId == id
        return HStack(spacing: 12) {
            Image(systemName: "line.3.horizontal")
                .font(.body)
                .foregroundStyle(Color(.tertiaryLabel))
                .frame(width: Self.iconColumnWidth, height: rowHeight)
                .contentShape(Rectangle())
                .gesture(dragGesture(for: id))
                .accessibilityHidden(true)
            Text(id.title)
                .foregroundStyle(isOn ? Color.primary : Color(.tertiaryLabel))
                .accessibilityHidden(true)  // 스위치 이름으로 읽힘
            Spacer(minLength: 8)
            Toggle(isOn: Binding(
                get: { isOn },
                set: { store.setHidden(!$0, id, in: period) }
            )) {
                Text(id.title)
            }
            .labelsHidden()
        }
        .padding(.horizontal, 14)
        .frame(height: rowHeight)
        .background(Color(.secondarySystemGroupedBackground))
        .overlay(alignment: .bottom) { if !isDragging { rowDivider } }
        .shadow(color: .black.opacity(isDragging ? 0.15 : 0), radius: 8, y: 2)
        .scaleEffect(isDragging ? 1.02 : 1)
        .offset(y: isDragging ? dragOffset : 0)
        .zIndex(isDragging ? 1 : 0)
        // 끌고 있는 줄은 자리 이동 애니메이션을 빼야 손가락을 바로 따라옴 (다른 줄만 부드럽게 비켜남)
        .transaction { if isDragging { $0.animation = nil } }
        .accessibilityElement(children: .combine)
        .accessibilityAction(named: Text("위로 옮기기")) { moveByOne(id, up: true) }
        .accessibilityAction(named: Text("아래로 옮기기")) { moveByOne(id, up: false) }
    }

    private var rowDivider: some View {
        Rectangle()
            .fill(Color(.separator))
            .frame(height: 0.5)
            .padding(.leading, 14 + Self.iconColumnWidth + 12)
    }

    // MARK: - 끌기

    private func dragGesture(for id: ReportCardID) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .named(Self.rowsSpace))
            .onChanged { value in
                if draggingId == nil {
                    draggingId = id
                    dragStartIndex = workingOrder.firstIndex(of: id) ?? 0
                }
                let translation = value.translation.height
                let steps = Int((translation / rowHeight).rounded())
                let target = min(max(dragStartIndex + steps, 0), workingOrder.count - 1)
                if let current = workingOrder.firstIndex(of: id), current != target {
                    withAnimation(.snappy(duration: 0.2)) {
                        workingOrder.remove(at: current)
                        workingOrder.insert(id, at: target)
                    }
                }
                // 줄이 새 자리로 옮겨진 만큼 빼서 손가락 아래에 그대로 붙어 있게
                dragOffset = translation - CGFloat(target - dragStartIndex) * rowHeight
            }
            .onEnded { _ in
                store.setOrder(workingOrder, for: period)
                withAnimation(.snappy(duration: 0.2)) {
                    draggingId = nil
                    dragOffset = 0
                }
            }
    }

    /// VoiceOver 「위로/아래로 옮기기」
    private func moveByOne(_ id: ReportCardID, up: Bool) {
        guard let index = workingOrder.firstIndex(of: id) else { return }
        let target = up ? index - 1 : index + 1
        guard workingOrder.indices.contains(target) else { return }
        withAnimation(.snappy) { workingOrder.swapAt(index, target) }
        store.setOrder(workingOrder, for: period)
    }
}
