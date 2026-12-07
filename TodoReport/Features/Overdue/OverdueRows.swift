import SwiftUI

// MARK: - 줄 (스와이프·메뉴·고르기)

struct OverdueInteractiveRow: View {
    let todo: Todo
    let isSelectionMode: Bool
    let isSelected: Bool
    let onCheckboxTap: () -> Void
    let onTitleTap: () -> Void
    let onToggleSelection: () -> Void
    let onAction: (OverdueRowAction) -> Void

    var body: some View {
        let row = OverdueTodoRow(
            todo: todo,
            isSelectionMode: isSelectionMode,
            isSelected: isSelected,
            onCheckboxTap: onCheckboxTap,
            onTitleTap: onTitleTap
        )
        .contentShape(Rectangle())

        if isSelectionMode {
            row
                .onTapGesture { onToggleSelection() }
                .accessibilityAddTraits(.isButton)
                .accessibilityValue(isSelected ? String(localized: "선택됨") : String(localized: "선택 안 됨"))
        } else {
            row
                .contextMenu {
                    ForEach(OverdueRowAction.contextMenu) { action in
                        Button(role: action.isDestructive ? .destructive : nil) {
                            onAction(action)
                        } label: {
                            Label(action.title, systemImage: action.systemImage)
                        }
                    }
                }
                .swipeActions(edge: .leading, allowsFullSwipe: true) {
                    ForEach(OverdueRowAction.leadingSwipe) { action in
                        Button {
                            onAction(action)
                        } label: {
                            Label(action.title, systemImage: action.systemImage)
                        }
                        .tint(action.tint)
                    }
                }
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    ForEach(OverdueRowAction.trailingSwipe) { action in
                        Button(role: action.isDestructive ? .destructive : nil) {
                            onAction(action)
                        } label: {
                            Label(action.title, systemImage: action.systemImage)
                        }
                        .labelStyle(.iconOnly)
                        .tint(action.isDestructive ? nil : action.tint)
                    }
                }
        }
    }
}

// MARK: - 줄 모양

/// 완료는 동그라미(앱 공통), 고르기는 네모 — 둘이 헷갈리지 않게
struct OverdueTodoRow: View {
    let todo: Todo
    let isSelectionMode: Bool
    let isSelected: Bool
    let onCheckboxTap: () -> Void
    let onTitleTap: () -> Void

    private let completedCheckboxOpacity: Double = 0.55

    private var firstLineHeight: CGFloat {
        UIFont.preferredFont(forTextStyle: .body).lineHeight
    }

    private var dateText: String? {
        todo.date?.formatted(.dateTime.month(.abbreviated).day().weekday(.abbreviated))
    }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if isSelectionMode {
                OverdueSelectionCheckbox(isSelected: isSelected)
                    .frame(height: firstLineHeight)
                    .accessibilityHidden(true)
            } else {
                Button(action: onCheckboxTap) {
                    Image(systemName: todo.isCompleted ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(
                            todo.isCompleted
                            ? AppTheme.shared.accent.opacity(completedCheckboxOpacity)
                            : Color(.tertiaryLabel)
                        )
                        .frame(height: firstLineHeight)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(String(localized: "완료 토글"))
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(todo.title)
                    .font(.body)
                    .foregroundStyle(todo.isCompleted ? .secondary : .primary)
                    .strikethrough(todo.isCompleted)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                    .onTapGesture { onTitleTap() }
                    .allowsHitTesting(!isSelectionMode)

                if let dateText {
                    Text(dateText)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let memo = todo.memo, !memo.isEmpty {
                    Text(memo)
                        .font(.system(size: 14, weight: .regular))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, 6)
    }
}

// MARK: - 고르기 네모

struct OverdueSelectionCheckbox: View {
    let isSelected: Bool
    private let size: CGFloat = 18

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(isSelected ? Color.blue : Color.clear)
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .strokeBorder(isSelected ? Color.blue : Color(.tertiaryLabel), lineWidth: 1.5)
            if isSelected {
                Image(systemName: "checkmark")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.white)
            }
        }
        .frame(width: size, height: size)
        .frame(maxHeight: .infinity, alignment: .center)
    }
}

// MARK: - 칸 머리 (7일 이전 · 30일 이전)

struct OverdueBucketHeader: View {
    let title: String
    let count: Int
    let isExpanded: Bool

    private var checkboxColumnWidth: CGFloat {
        UIFont.preferredFont(forTextStyle: .title3).lineHeight
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.primary)
                .frame(width: checkboxColumnWidth, alignment: .center)
                .rotationEffect(.degrees(isExpanded ? 90 : 0))
            Text("\(title) (\(count))")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            Spacer(minLength: 0)
        }
        .contentShape(Rectangle())
        .accessibilityLabel("\(title), \(count)")
        .accessibilityAddTraits(.isButton)
    }
}
