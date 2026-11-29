import SwiftUI

/// 리포트의 잠긴 내용 안내 한 줄 (무료): 🔒 + 설명 + 「Pro ›」. 누르면 구독 화면.
/// 리포트 잠금은 모두 이 모양으로 통일 (설정·메뉴의 「이건 Pro 기능」 표시는 `ProBadge` 왕관)
struct ProLockedHint: View {
    let text: LocalizedStringKey
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "lock.fill")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                Text(text)
                    .font(.footnote)
                    .foregroundStyle(Color.primary.opacity(0.8))
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Text(verbatim: "Pro ›")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
