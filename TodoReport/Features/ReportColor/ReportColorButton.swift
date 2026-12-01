import SwiftUI

/// 범례를 감싸 탭하면 리포트 색 고르기 창을 여는 버튼.
/// 범례 앞에 작은 「Tap」 알약(흰 바탕 + 가는 진한 테두리)을 늘 붙여 누를 수 있다는 걸 알린다
/// (말풍선·팔레트·손가락 아이콘을 거쳐 알약으로 결정, 니나 2026-12-01)
struct ReportColorButton<Label: View>: View {
    let kind: ReportColorKind
    @ViewBuilder let label: () -> Label

    @State private var isPicking = false

    var body: some View {
        Button {
            isPicking = true
        } label: {
            HStack(spacing: ReportColorTapPill.spacing) {
                tapPill
                label()
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(kind.pickerTitle))
        .accessibilityHint(Text("색 바꾸기"))
        .sheet(isPresented: $isPicking) {
            ReportColorPickerView(kind: kind)
        }
    }

    /// 디자인 요소로 영어 「Tap」 고정 (번역하지 않음). 다크 모드는 검정 바탕 + 흰 테두리로 자동 반전
    private var tapPill: some View {
        Text(verbatim: "Tap")
            .font(.system(size: ReportColorTapPill.fontSize, weight: .semibold))
            .foregroundStyle(.primary)
            .padding(.horizontal, ReportColorTapPill.horizontalPadding)
            .padding(.vertical, ReportColorTapPill.verticalPadding)
            .background(Color(.systemBackground), in: Capsule())
            .overlay {
                Capsule().strokeBorder(Color.primary.opacity(0.85), lineWidth: ReportColorTapPill.lineWidth)
            }
            .accessibilityHidden(true)
    }
}

/// 「Tap」 알약 크기 (제네릭 타입 안에는 static 상수를 못 둬서 밖에 둠)
private enum ReportColorTapPill {
    static let fontSize: CGFloat = 9
    static let horizontalPadding: CGFloat = 6
    static let verticalPadding: CGFloat = 2
    static let lineWidth: CGFloat = 0.75
    static let spacing: CGFloat = 5
}
