import SwiftUI

/// 묶음 이름 정하기 (새로 묶기·이름 바꾸기).
/// iOS 알림창 안에는 알약을 넣을 수 없어서 알림창 모양의 작은 팝업으로 만든다.
/// 알약을 누르면 입력칸에 채워지고, 고쳐 쓴 뒤 저장
struct TodoBundleNamePopup: View {
    let isRename: Bool
    let placeholder: String
    let suggestions: [String]
    @Binding var text: String
    let onCancel: () -> Void
    let onConfirm: () -> Void

    var body: some View {
        ZStack {
            // 알림창처럼 바깥을 눌러도 닫히지 않음 (쓰던 이름이 날아가지 않게)
            Color.black.opacity(0.25)
                .ignoresSafeArea()
                .accessibilityHidden(true)

            VStack(spacing: 0) {
                VStack(spacing: 12) {
                    (isRename ? Text("묶음 이름 바꾸기") : Text("묶음 이름"))
                        .font(.headline)
                    Text("비워 두면 「첫 할 일 외 N개」로 정해져요.")
                        .font(.footnote)
                        .foregroundStyle(Color(.secondaryLabel))
                        .multilineTextAlignment(.center)
                    AutoFocusTextField(
                        text: $text,
                        placeholder: placeholder,
                        textStyle: .body,
                        onReturn: {
                            onConfirm()
                            return false
                        }
                    )
                    .frame(height: 36)
                    .padding(.horizontal, 10)
                    .background(Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    if !suggestions.isEmpty {
                        suggestionRow
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 20)
                .padding(.bottom, 16)

                Divider()
                HStack(spacing: 0) {
                    Button(action: onCancel) {
                        // 다른 확인창(시스템 알림창·화면 위 버튼)의 「취소」와 같은 기본 글자색
                        Text("취소")
                            .foregroundStyle(Color(.label))
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                    Divider().frame(height: 44)
                    Button(action: onConfirm) {
                        (isRename ? Text("저장") : Text("묶기"))
                            .fontWeight(.semibold)
                            .foregroundStyle(AppTheme.shared.accent)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.borderless)
                }
            }
            .frame(maxWidth: 300)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .shadow(color: .black.opacity(0.15), radius: 20, y: 8)
            .padding(.horizontal, 24)
        }
    }

    /// 입력칸 아래 작은 알약 (가로로 밀어 봄)
    private var suggestionRow: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(suggestions, id: \.self) { name in
                    let isCurrent = text.trimmingCharacters(in: .whitespaces) == name
                    Button {
                        text = name
                    } label: {
                        // 고른 알약: 연한 포인트 컬러 바탕, 글자는 보통 굵기·기본 글자색 (차분하게)
                        Text(verbatim: name)
                            .font(.footnote)
                            .foregroundStyle(Color(.label))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                isCurrent ? AppTheme.shared.accent.opacity(0.18) : Color(.tertiarySystemFill),
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isCurrent ? .isSelected : [])
                }
            }
        }
    }
}
