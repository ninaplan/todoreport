import SwiftUI

/// 투두 탭 묶음 줄: 완료 원(모두 완료/취소) · 묶음 아이콘 · 이름 · 2/5 · 펼침 화살표.
/// 줄을 누르면 펼치기/접기. 체크 원·글자 크기는 할 일 줄(`TodoRow`)과 같게
struct TodoBundleHeaderRow: View {
    let bundle: TodoBundleInfo
    let isExpanded: Bool
    let onToggleAll: () -> Void
    let onToggleExpanded: () -> Void

    private var firstLineHeight: CGFloat {
        UIFont.preferredFont(forTextStyle: .body).lineHeight
    }

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            Button(action: onToggleAll) {
                Image(systemName: bundle.isAllDone ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(bundle.isAllDone ? AppTheme.shared.accent.opacity(0.55) : Color(.tertiaryLabel))
                    .frame(height: firstLineHeight)
                    .animation(.easeInOut(duration: 0.15), value: bundle.isAllDone)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("모두 완료 토글"))

            Button(action: onToggleExpanded) {
                HStack(spacing: 6) {
                    Image(systemName: "square.stack")
                        .font(.footnote)
                        .foregroundStyle(Color(.secondaryLabel))
                    TodoBundleTitleText(bundle: bundle)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(bundle.isAllDone ? Color(.secondaryLabel) : Color(.label))
                    if bundle.isPinned {
                        // 할 일 고정과 같은 표시
                        Image(systemName: "pin.fill")
                            .font(.caption)
                            .foregroundStyle(AppTheme.shared.accent)
                            .accessibilityLabel(Text("고정됨"))
                    }
                    if let progress = bundle.progressText {
                        Text(verbatim: progress)
                            .font(.footnote)
                            .monospacedDigit()
                            .foregroundStyle(Color(.secondaryLabel))
                            .fixedSize()
                    }
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Color(.tertiaryLabel))
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .animation(.easeInOut(duration: 0.2), value: isExpanded)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: bundle.displayTitle))
            .accessibilityValue(isExpanded ? Text("펼침") : Text("접힘"))
        }
        .padding(.vertical, 8)
    }
}

/// 할 일 고르기 모드 한 줄 (묶기·묶음에 추가). 선택은 사각형 — 완료 체크 원과 헷갈리지 않게
struct TodoBundleSelectRow: View {
    let todo: Todo
    let isSelected: Bool
    /// 이미 다른 묶음에 든 할 일이면 그 묶음 이름 (오른쪽 작은 이름표)
    var bundleTitle: String? = nil
    /// 다른 묶음에 들었거나 완료한 할 일 → 흐리게 (고를 수는 있음 — 고르면 이 묶음으로 옮겨 옴)
    var isDimmed: Bool = false
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 8) {
                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                    .font(.title3)
                    .foregroundStyle(isSelected ? AppTheme.shared.accent : Color(.tertiaryLabel))
                Text(todo.title)
                    .foregroundStyle(todo.isCompleted ? Color(.secondaryLabel) : Color(.label))
                    .strikethrough(todo.isCompleted, color: Color(.secondaryLabel))
                    .lineLimit(1)
                Spacer(minLength: 0)
                if let bundleTitle {
                    TodoBundleTag(title: bundleTitle)
                }
            }
            .opacity(isDimmed && !isSelected ? 0.45 : 1)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

/// 목록 아래 가운데 떠 있는 모드 바 (순서 바꾸기·할 일 묶기). 엄지가 닿는 자리에 「완료」·「묶기」
struct TodoModeBottomBar: View {
    let message: LocalizedStringKey
    /// 왼쪽 「취소」 (없으면 숨김)
    var onCancel: (() -> Void)? = nil
    let actionTitle: Text
    var isActionEnabled: Bool = true
    let onAction: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            if let onCancel {
                Button("취소", action: onCancel)
                    .font(.subheadline)
                    .foregroundStyle(Color(.secondaryLabel))
                    .buttonStyle(.plain)
            }
            Text(message)
                .font(.subheadline)
                .foregroundStyle(Color(.secondaryLabel))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
            Button(action: onAction) {
                actionTitle
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(isActionEnabled ? Color.white : Color(.tertiaryLabel))
                    .padding(.horizontal, 14)
                    .frame(height: 32)
                    .background(
                        isActionEnabled ? AppTheme.shared.accent : Color(.tertiarySystemFill),
                        in: Capsule()
                    )
            }
            .buttonStyle(.plain)
            .disabled(!isActionEnabled)
        }
        .padding(.leading, 18)
        .padding(.trailing, 8)
        .frame(height: 48)
        .glassEffect(.regular, in: .capsule)
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
    }
}

/// 고르기 목록의 묶음 이름표 (이미 이 묶음에 든 할 일)
struct TodoBundleTag: View {
    let title: String

    var body: some View {
        HStack(spacing: 3) {
            Image(systemName: "square.stack")
            Text(verbatim: title)
                .lineLimit(1)
        }
        .font(.caption)
        .foregroundStyle(Color(.secondaryLabel))
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
        .frame(maxWidth: 140, alignment: .trailing)
        .fixedSize(horizontal: false, vertical: true)
    }
}
