import SwiftUI

/// 빈 칸을 눌렀을 때 뜨는 간단한 팝업: 그날 할 일 고르기 / 새 할 일 추가.
/// 한 목록으로 보여주고, 이미 넣은 할 일은 아래로 내리고 시간 태그만 단다 (다시 넣을 수 있음).
/// 맨 위엔 그날 묶음(투두 탭 묶음 포함) → 누르면 묶음 블록.
/// 「묶음 블록 만들기」를 누르면 묶음 모드: 줄마다 체크 → 「만들기」로 새 묶음(투두 탭에도 생김)을 블록에. 이름은 기본 이름
struct TimeBlockTodoPickerPopup: View {
    let request: TimeBlockSlotRequest
    let options: [TimeBlockTodoOption]
    let onPick: (TimeBlockTodoOption) -> Void
    let onCreate: (String) -> Void
    /// 그날 묶음들
    let bundles: [TodoBundleInfo]
    /// 그날 이미 블록에 넣은 묶음별 블록 시간 합계 (분) — 아래로 내리고 연하게
    var bundlePlacedMinutes: [String: Int] = [:]
    let onPickBundle: (TodoBundleInfo) -> Void
    /// 묶음 블록 만들기 (고른 할 일 id, 고른 순서대로)
    let onCreateBundle: ([String]) -> Void
    let onClose: () -> Void

    @State private var newTitle = ""
    /// 묶음 모드 (팝업 안에서만 쓰는 화면 상태)
    @State private var isBundleMode = false
    /// 고른 순서대로 (기본 이름 「첫 할 일 외 N개」의 첫 할 일 = 처음 고른 것)
    @State private var selectedIds: [String] = []

    private static let rowHeight: CGFloat = 44
    private static let maxListHeight: CGFloat = 300

    /// 이미 넣은 줄(할 일·묶음)은 연하게 (다시 눌러 넣을 수는 있음)
    private static let placedOpacity: Double = 0.45

    private var unplacedBundles: [TodoBundleInfo] { bundles.filter { bundlePlacedMinutes[$0.id] == nil } }
    private var placedBundles: [TodoBundleInfo] { bundles.filter { bundlePlacedMinutes[$0.id] != nil } }

    /// 안 넣은 할 일 먼저, 이미 넣은 할 일은 아래로.
    /// 묶음에 든 할 일은 빼고 맨 위 묶음 줄로만 고른다 (같은 할 일이 묶음 블록·혼자 블록에 겹치지 않게)
    private var sortedOptions: [TimeBlockTodoOption] {
        let bundled = bundleTitleByTodoId
        let visible = options.filter { bundled[$0.id] == nil }
        return visible.filter { !$0.isPlaced } + visible.filter(\.isPlaced)
    }

    private var rangeTitle: String {
        let start = TimeBlockLayout.date(day: request.day, minute: request.startMinute)
        let end = TimeBlockLayout.date(day: request.day, minute: request.endMinute)
        return "\(start.formatted(date: .omitted, time: .shortened)) – \(end.formatted(date: .omitted, time: .shortened))"
    }

    /// 목록이 짧으면 팝업도 짧게 (묶음 만들기 줄 포함)
    private var listHeight: CGFloat {
        let showsBundleRow = !isBundleMode && options.count >= TodoBundle.minimumTodoCount
        let bundleRows = isBundleMode ? 0 : bundles.count
        let optionRows = isBundleMode ? options.count : sortedOptions.count
        let rows = optionRows + bundleRows + (showsBundleRow ? 1 : 0)
        let content = CGFloat(rows) * Self.rowHeight + 8
        return min(max(content, 60), Self.maxListHeight)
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
                if isBundleMode {
                    Text("할 일을 2개 이상 골라 주세요.")
                        .font(.footnote)
                        .foregroundStyle(Color(.secondaryLabel))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                    Divider()
                }
                list
                Divider()
                if isBundleMode {
                    bundleFooter
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                } else {
                    newTodoRow
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                }
            }
            .frame(maxWidth: 340)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.15), radius: 20, y: 8)
            .padding(.horizontal, 24)
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 2) {
                (isBundleMode ? Text("묶음 블록") : Text("이 시간에 할 일"))
                    .font(.caption)
                    .foregroundStyle(Color(.secondaryLabel))
                Text(rangeTitle)
                    .font(.headline)
                    .monospacedDigit()
            }
            Spacer()
            Button(action: onClose) {
                Image(systemName: "xmark")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(.secondaryLabel))
                    .frame(width: 28, height: 28)
                    .background(Color(.tertiarySystemFill), in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("닫기"))
        }
        .padding(16)
    }

    @ViewBuilder
    private var list: some View {
        if options.isEmpty {
            Text("이 날짜에 할 일이 없어요. 새 할 일을 추가해 주세요.")
                .font(.subheadline)
                .foregroundStyle(Color(.secondaryLabel))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(16)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    if !isBundleMode {
                        ForEach(unplacedBundles) { bundleRow($0) }
                        // 할 일이 2개 이상일 때만 묶을 수 있다
                        if options.count >= TodoBundle.minimumTodoCount {
                            startBundleRow
                        }
                    }
                    if isBundleMode {
                        ForEach(bundleModeOptions) { bundleOptionRow($0) }
                    } else {
                        // 안 넣은 할 일 → 이미 넣은 묶음 → 이미 넣은 할 일 (넣은 것은 아래·연하게)
                        ForEach(sortedOptions.filter { !$0.isPlaced }) { optionRow($0) }
                        ForEach(placedBundles) { bundleRow($0) }
                        ForEach(sortedOptions.filter(\.isPlaced)) { optionRow($0) }
                    }
                }
                // 두 모드가 같은 할 일 id를 써서 예전 줄(원)이 남던 문제 → 모드가 바뀌면 목록을 새로 그림
                .id(isBundleMode)
                .padding(.horizontal, 16)
                .padding(.bottom, 8)
            }
            .frame(height: listHeight)
        }
    }

    private func optionRow(_ option: TimeBlockTodoOption) -> some View {
        Button {
            onPick(option)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: option.isCompleted ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(option.isCompleted ? AppTheme.shared.accent.opacity(0.55) : Color(.tertiaryLabel))
                Text(option.title)
                    .foregroundStyle(Color(.label))
                    .strikethrough(option.isCompleted, color: Color(.secondaryLabel))
                    .lineLimit(1)
                Spacer(minLength: 8)
                // 이미 넣은 할 일: 시작 시각 대신 그날 블록 시간 합계 하나 (블록이 여러 개여도 한 칸)
                if option.isPlaced {
                    Text(verbatim: option.placedTotalText)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(Color(.secondaryLabel))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .fixedSize()
                }
            }
            .opacity(option.isPlaced ? Self.placedOpacity : 1)
            .frame(height: Self.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: - 묶음 블록

    /// 목록 맨 위 「묶음 블록 만들기」
    private var startBundleRow: some View {
        Button {
            withAnimation(.easeOut(duration: 0.18)) {
                isBundleMode = true
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "plus.square.on.square")
                    .foregroundStyle(AppTheme.shared.accent)
                Text("묶음 블록 만들기")
                    .foregroundStyle(AppTheme.shared.accent)
                Spacer(minLength: 8)
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Color(.tertiaryLabel))
            }
            .frame(height: Self.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// 그날 묶음 한 줄 → 누르면 그 묶음을 블록에
    private func bundleRow(_ bundle: TodoBundleInfo) -> some View {
        Button {
            onPickBundle(bundle)
        } label: {
            HStack(spacing: 8) {
                Image(systemName: "square.stack")
                    .foregroundStyle(Color(.secondaryLabel))
                TodoBundleTitleText(bundle: bundle)
                    .foregroundStyle(Color(.label))
                Spacer(minLength: 8)
                if let minutes = bundlePlacedMinutes[bundle.id] {
                    // 이미 넣은 묶음: 할 일 줄과 같은 블록 시간 합계 태그
                    Text(verbatim: TimeBlockTodoOption.durationText(minutes))
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(Color(.secondaryLabel))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .fixedSize()
                } else if let progress = bundle.progressText {
                    Text(verbatim: progress)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(Color(.secondaryLabel))
                        .fixedSize()
                }
            }
            .opacity(bundlePlacedMinutes[bundle.id] != nil ? Self.placedOpacity : 1)
            .frame(height: Self.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// 할 일 → 이미 들어 있는 묶음 이름
    private var bundleTitleByTodoId: [String: String] {
        var map: [String: String] = [:]
        for bundle in bundles {
            for todo in bundle.todos where map[todo.id] == nil {
                map[todo.id] = bundle.displayTitle
            }
        }
        return map
    }

    /// 묶음 모드 목록: 안 묶인 할 일 먼저, 다른 묶음에 든 할 일·완료한 할 일은 아래로 (흐리게, 고르면 옮겨 옴)
    private var bundleModeOptions: [TimeBlockTodoOption] {
        let bundled = bundleTitleByTodoId
        let primary = options.filter { !$0.isCompleted && bundled[$0.id] == nil }
        let secondary = options.filter { $0.isCompleted || bundled[$0.id] != nil }
        return primary + secondary
    }

    /// 묶음 만들기에서 고르는 줄. 선택 표시는 사각형 (완료 체크 원과 헷갈리지 않게)
    private func bundleOptionRow(_ option: TimeBlockTodoOption) -> some View {
        let isSelected = selectedIds.contains(option.id)
        let bundleTitle = bundleTitleByTodoId[option.id]
        let isDimmed = option.isCompleted || bundleTitle != nil
        return Button {
            if isSelected {
                selectedIds.removeAll { $0 == option.id }
            } else {
                selectedIds.append(option.id)
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .foregroundStyle(isSelected ? AppTheme.shared.accent : Color(.tertiaryLabel))
                Text(option.title)
                    .foregroundStyle(option.isCompleted ? Color(.secondaryLabel) : Color(.label))
                    .strikethrough(option.isCompleted, color: Color(.secondaryLabel))
                    .lineLimit(1)
                Spacer(minLength: 8)
                if let bundleTitle {
                    TodoBundleTag(title: bundleTitle)
                } else if option.isPlaced {
                    Text(verbatim: option.placedTotalText)
                        .font(.caption)
                        .monospacedDigit()
                        .foregroundStyle(Color(.secondaryLabel))
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .fixedSize()
                }
            }
            .opacity(isDimmed && !isSelected ? 0.45 : 1)
            .frame(height: Self.rowHeight)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var canCreateBundle: Bool { selectedIds.count >= TodoBundle.minimumTodoCount }

    /// 아래: 취소(일반 고르기로) · 만들기 (N)
    private var bundleFooter: some View {
        HStack(spacing: 12) {
            Button("취소") {
                withAnimation(.easeOut(duration: 0.18)) {
                    isBundleMode = false
                    selectedIds = []
                }
            }
            .buttonStyle(.borderless)
            .foregroundStyle(Color(.secondaryLabel))
            Spacer()
            // 2개 미만이면 흐린 버튼 (안내는 위에)
            Button {
                onCreateBundle(selectedIds)
            } label: {
                Text("만들기 (\(selectedIds.count))")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(canCreateBundle ? Color.white : Color(.tertiaryLabel))
                    .padding(.horizontal, 16)
                    .frame(height: 34)
                    .background(canCreateBundle ? AppTheme.shared.accent : Color(.tertiarySystemFill), in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(!canCreateBundle)
        }
    }

    private var newTodoRow: some View {
        HStack(spacing: 8) {
            Image(systemName: "plus.circle.fill")
                .foregroundStyle(AppTheme.shared.accent)
            AutoFocusTextField(
                text: $newTitle,
                placeholder: String(localized: "새 할 일"),
                textStyle: .body,
                autoFocus: false,
                onReturn: {
                    submitNewTodo()
                    return false
                }
            )
            .frame(height: 30)
            if !newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Button("추가") {
                    submitNewTodo()
                }
                .buttonStyle(.borderless)
                .tint(AppTheme.shared.accent)
            }
        }
    }

    private func submitNewTodo() {
        let trimmed = newTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        newTitle = ""
        onCreate(trimmed)
    }
}
