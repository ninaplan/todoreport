#if DEBUG
import SwiftUI

/// 확인용 미리보기 (앱에는 안 들어감). 블록 길이 × 상태 × 글자 크기 × 폭을 한 화면에 늘어놓아
/// 「글자가 잘리지 않는지」를 실기기 없이 확인한다. Xcode 캔버스에서 위쪽 탭으로 미리보기를 바꿔 본다.
struct TimeBlockCardPreviewGrid: View {
    /// 1분 = 몇 pt (기본 1.1, 「하루 한눈에 보기」는 약 0.3~0.6)
    var scale: CGFloat = TimeBlockLayout.pointsPerMinute
    /// 블록 폭 (iPhone Pro 402pt → 308, SE 375pt → 281)
    var width: CGFloat = 308

    private static let day = Calendar.current.startOfDay(for: .now)
    private static let durations = [15, 30, 45, 50, 60, 75, 90, 120, 180]

    private enum Kind: CaseIterable {
        case planned, current, completed, memo

        var label: String {
            switch self {
            case .planned: "예정"
            case .current: "진행 중"
            case .completed: "완료"
            case .memo: "메모 있음"
            }
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(Self.durations, id: \.self) { minutes in
                    ForEach(Kind.allCases, id: \.self) { kind in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(verbatim: "\(minutes)분 · \(kind.label)")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                            card(minutes: minutes, kind: kind)
                                .frame(width: width)
                        }
                    }
                }
                ForEach([15, 30, 60], id: \.self) { minutes in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(verbatim: "\(minutes)분 · 제안 블록")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        TimeBlockSuggestionCardView(
                            suggestion: TimeBlockSuggestion(id: "s\(minutes)", todoId: "s\(minutes)", title: "물 1리터 마실 준비", startMinute: 9 * 60),
                            day: Self.day,
                            endMinute: 9 * 60 + minutes,
                            pointsPerMinute: scale
                        )
                        .frame(width: width)
                    }
                }
            }
            .padding()
        }
        .background(Color(.systemGroupedBackground))
    }

    private func card(minutes: Int, kind: Kind) -> some View {
        let start = 8 * 60
        let entry = TimeBlockEntry(
            block: TimeBlock(id: "\(minutes)-\(kind)", plannerId: nil, todoId: "t", day: Self.day, startMinute: start, endMinute: start + minutes, alarmEnabled: true),
            title: "아주 긴 이름의 할 일 — 독서 10 페이지 읽고 정리하기",
            isCompleted: kind == .completed,
            categoryColorHex: "#FD6845",
            categoryIcon: nil,
            memo: kind == .memo ? "메모가 여러 줄이면 블록 높이에 맞춰 3줄, 2줄, 1줄 순서로 줄어든다. 넘치면 끝이 줄임표로 바뀐다." : nil
        )
        let status: TimeBlockStatus = switch kind {
        case .current: .current
        case .completed: .completed
        case .planned, .memo: .planned
        }
        return TimeBlockCardView(
            entry: entry,
            status: status,
            displayStartMinute: start,
            displayEndMinute: start + minutes,
            now: TimeBlockLayout.date(day: Self.day, minute: start + 10),
            pointsPerMinute: scale
        )
    }
}

#Preview("기본 크기 · 기본 글씨") {
    TimeBlockCardPreviewGrid()
}

#Preview("기본 크기 · 큰 글씨") {
    TimeBlockCardPreviewGrid()
        .environment(\.dynamicTypeSize, .xxxLarge)
}

#Preview("기본 크기 · 가장 큰 글씨") {
    TimeBlockCardPreviewGrid()
        .environment(\.dynamicTypeSize, .accessibility3)
}

#Preview("한눈에 보기 0.46 · 기본 글씨") {
    TimeBlockCardPreviewGrid(scale: 0.46)
}

#Preview("한눈에 보기 0.3 · 기본 글씨") {
    TimeBlockCardPreviewGrid(scale: 0.3)
}

#Preview("작은 폰(SE) 폭 · 큰 글씨") {
    TimeBlockCardPreviewGrid(width: 281)
        .environment(\.dynamicTypeSize, .xxxLarge)
}
#endif
