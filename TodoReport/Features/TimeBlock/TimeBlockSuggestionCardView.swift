import SwiftUI

/// 제안 블록 카드 — 점선 테두리 + 흐린 글자 + 반복 아이콘 (투두 탭 「예정」 줄과 같은 느낌).
/// 체크·길이 조절·이동 없음. 탭만 받는다.
struct TimeBlockSuggestionCardView: View {
    let suggestion: TimeBlockSuggestion
    let day: Date
    let endMinute: Int
    var pointsPerMinute: CGFloat = TimeBlockLayout.pointsPerMinute
    var onTap: () -> Void = {}

    private static let cornerRadius: CGFloat = 12

    private var height: CGFloat {
        max(CGFloat(endMinute - suggestion.startMinute) * pointsPerMinute - TimeBlockLayout.blockGap, 2)
    }

    private var startText: String {
        TimeBlockLayout.date(day: day, minute: suggestion.startMinute)
            .formatted(date: .omitted, time: .shortened)
    }

    var body: some View {
        Button(action: onTap) {
            content
                // 세로 가운데 (메모 없는 블록 카드와 같게)
                .frame(maxWidth: .infinity, minHeight: 0, maxHeight: .infinity, alignment: .leading)
                .frame(height: height)
                .background {
                    RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                        .fill(Color(.secondarySystemGroupedBackground).opacity(0.45))
                }
                .overlay {
                    RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous)
                        .strokeBorder(Color(.tertiaryLabel), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                }
                .clipShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: Self.cornerRadius, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "\(suggestion.title), \(String(localized: "제안 블록")), \(startText)"))
        .accessibilityAddTraits(.isButton)
    }

    /// 블록 카드와 같은 규칙: 숫자 기준 없이 실제로 들어가는 첫 번째 모양 (보통 → 작은 → 아주 작은 → 테두리만)
    private var content: some View {
        ViewThatFits(in: .vertical) {
            row(size: .normal, verticalPadding: 8)
            row(size: .normal, verticalPadding: 4)
            row(size: .compact, verticalPadding: 2)
            row(size: .compact, verticalPadding: 0)
            row(size: .tiny, verticalPadding: 0)
            Color.clear
        }
    }

    private enum RowSize {
        case normal, compact, tiny
    }

    /// 원 자리 크기 — 진짜 블록 카드의 체크 원 칸(20 / 14 / 12)과 같게 → 제목 시작 위치가 맞는다
    private func circleSide(for size: RowSize) -> CGFloat {
        switch size {
        case .normal: 20
        case .compact: 14
        case .tiny: 12
        }
    }

    /// 점선 원은 같은 크기여도 더 커 보여서 진짜 체크 원(칸 - 2)보다 한 단계 작게
    private func circleGlyphSize(for size: RowSize) -> CGFloat {
        switch size {
        case .normal: 16
        case .compact: 11
        case .tiny: 9
        }
    }

    private func titleFont(for size: RowSize) -> Font {
        switch size {
        case .normal: .subheadline
        case .compact: .caption
        case .tiny: .caption2
        }
    }

    private func row(size: RowSize, verticalPadding: CGFloat) -> some View {
        let side = circleSide(for: size)
        return HStack(spacing: 6) {
            Image(systemName: "circle.dashed")
                .font(.system(size: circleGlyphSize(for: size)))
                .foregroundStyle(Color(.tertiaryLabel))
                // 진짜 블록의 체크 원 칸과 같은 폭·왼쪽 당김
                .frame(width: side + 8, height: side)
                .padding(.leading, -4)
            titleText(size: size)
                .font(titleFont(for: size))
                .foregroundStyle(Color(.secondaryLabel))
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(startText)
                .font(size == .normal ? .caption : .caption2)
                .foregroundStyle(Color(.tertiaryLabel))
                .monospacedDigit()
        }
        .padding(.horizontal, 10)
        .padding(.vertical, verticalPadding)
    }

    /// 보통 모양만 제목 끝에 반복 아이콘 (투두 탭 「예정」 줄처럼, NBSP로 줄바꿈 방지).
    /// 작은 모양은 아이콘이 줄 높이를 키워 진짜 블록보다 먼저 글자가 사라졌음 → 빼고 점선·흐린 글자로만 구분
    private func titleText(size: RowSize) -> Text {
        if size == .normal {
            return Text("\(Text(verbatim: suggestion.title))\u{00A0}\(Text(Image(systemName: "arrow.triangle.2.circlepath")).font(.caption))")
        }
        return Text(verbatim: suggestion.title)
    }
}
