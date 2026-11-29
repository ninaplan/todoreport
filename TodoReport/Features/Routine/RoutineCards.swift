import SwiftUI

/// 루틴 카드가 보여 줄 상태
enum RoutineCardState {
    /// 무료: 흐린 예시 + Pro 안내
    case locked
    /// Pro인데 루틴이 없음
    case empty
    case ready([RoutineStat])
}

// MARK: - 공통 모양

/// 루틴 하루 동그라미 (지킴 = 포인트 컬러 / 못 지킴 = 빈 원 / 쉬는 날 = 작은 점 / 할 날 아님 = 회색 / 오늘·미래 = 점선)
struct RoutineDayMark: View {
    let status: RoutineDayStatus
    let size: CGFloat

    var body: some View {
        ZStack {
            switch status {
            case .kept:
                Circle().fill(AppTheme.shared.accent)
            case .missed:
                Circle().strokeBorder(Color(.systemGray3), lineWidth: max(1.2, size * 0.08))
            case .rest:
                Circle().fill(Color(.systemGray3)).frame(width: size * 0.28, height: size * 0.28)
            case .pending, .upcoming:
                Circle().strokeBorder(Color(.systemGray3), style: StrokeStyle(lineWidth: 1, dash: [2, 2]))
            case .off:
                Circle().fill(Color(.systemGray6))
            }
        }
        .frame(width: size, height: size)
    }
}

/// 카드 아래 범례 한 줄
struct RoutineLegend: View {
    var body: some View {
        HStack(spacing: 12) {
            item(.kept, "지킨 날")
            item(.missed, "못 지킨 날")
            item(.rest, "쉬는 날")
            item(.off, "할 날 아님")
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .accessibilityHidden(true)
    }

    private func item(_ status: RoutineDayStatus, _ title: LocalizedStringKey) -> some View {
        HStack(spacing: 4) {
            RoutineDayMark(status: status, size: 9)
            Text(title)
        }
    }
}

/// 무료·루틴 없음 안내
private struct RoutineCardNotice: View {
    let state: RoutineCardState
    let onUpgrade: () -> Void

    var body: some View {
        switch state {
        case .locked:
            VStack(alignment: .leading, spacing: 10) {
                // 흐린 예시 두 줄
                VStack(spacing: 8) {
                    exampleRow(name: String(localized: "운동"), pattern: [1, 1, 0, 1, 1, 1, 2])
                    exampleRow(name: String(localized: "독서"), pattern: [1, 0, 1, 1, 2, 3, 3])
                }
                .opacity(0.35)
                .accessibilityHidden(true)
                Button(action: onUpgrade) {
                    Text("반복 할 일을 루틴으로 기록하면 여기서 볼 수 있어 · Pro ›")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(AppTheme.shared.accent)
                        .multilineTextAlignment(.leading)
                }
                .buttonStyle(.plain)
            }
        case .empty:
            // 다른 리포트 카드 빈 안내와 같은 모양 (subheadline · 가운데 · 위아래 8)
            Text("반복 할 일에서 「루틴으로 기록」을 켜면 여기에 모여")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .center)
                .padding(.vertical, 8)
        case .ready:
            EmptyView()
        }
    }

    /// 0·1 지킴 / 2 못 지킴 / 3 할 날 아님 (예시 그림용)
    private func exampleRow(name: String, pattern: [Int]) -> some View {
        HStack(spacing: 6) {
            Text(name).font(.subheadline.weight(.semibold)).frame(width: 64, alignment: .leading)
            ForEach(Array(pattern.enumerated()), id: \.offset) { _, value in
                RoutineDayMark(status: value == 2 ? .missed : value == 3 ? .off : .kept, size: 20)
                    .frame(maxWidth: .infinity)
            }
        }
    }
}

// MARK: - 주간 「이번 주 루틴」

/// 루틴 이름(세로) × 요일(가로). 오른쪽에 「지킨 날/할 날」, 아래 한 줄 발견
struct WeeklyRoutineCard: View {
    let state: RoutineCardState
    let onUpgrade: () -> Void

    private static let nameWidth: CGFloat = 76
    private static let markSize: CGFloat = 22
    private var today: Date { Calendar.current.startOfDay(for: .now) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("이번 주 루틴")
                .font(.subheadline.bold())  // 다른 리포트 카드 제목과 같게
            if case .ready(let stats) = state {
                grid(stats)
                RoutineLegend()
                if let note = Self.note(for: stats) {
                    Text(note)
                        .font(.footnote)
                        .foregroundStyle(Color.primary.opacity(0.8))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.tertiarySystemFill).opacity(0.5), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            } else {
                RoutineCardNotice(state: state, onUpgrade: onUpgrade)
            }
        }
        .padding(16)
        .reportCard()
    }

    private func grid(_ stats: [RoutineStat]) -> some View {
        let days = stats.first?.days.map(\.date) ?? []
        return VStack(spacing: 10) {
            HStack(spacing: 6) {
                Color.clear.frame(width: Self.nameWidth, height: 1)
                ForEach(days, id: \.self) { day in
                    Text(day, format: .dateTime.weekday(.narrow))
                        .font(.caption.weight(day == today ? .bold : .regular))
                        .foregroundStyle(day == today ? Color.primary : Color.secondary)
                        .frame(maxWidth: .infinity)
                }
                Color.clear.frame(width: 36, height: 1)
            }
            .accessibilityHidden(true)
            ForEach(stats) { stat in
                HStack(spacing: 6) {
                    // 카테고리별 완료율의 카테고리 이름과 같은 모양 (subheadline 보통 굵기)
                    Text(stat.title)
                        .font(.subheadline)
                        .lineLimit(1)
                        .frame(width: Self.nameWidth, alignment: .leading)
                    ForEach(stat.days) { day in
                        RoutineDayMark(status: day.status, size: Self.markSize)
                            .frame(maxWidth: .infinity)
                    }
                    Text(verbatim: "\(stat.keptCount)/\(stat.countedDays)")
                        .font(.caption.monospacedDigit())  // 카테고리별 완료율 「5/34개」와 같은 크기
                        .foregroundStyle(.secondary)
                        .frame(width: 36, alignment: .trailing)
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(stat.title))
                .accessibilityValue(Text("\(stat.countedDays)일 중 \(stat.keptCount)일 지킴"))
            }
        }
    }

    /// 한 줄 발견: 다 지킨 루틴 → 칭찬 / 2번 이상 빠진 루틴 → 다음 주 제안 / 없으면 숨김
    static func note(for stats: [RoutineStat]) -> String? {
        if let perfect = stats.first(where: { $0.countedDays >= 3 && $0.keptCount == $0.countedDays }) {
            return String(localized: "「\(perfect.title)」 이번 주 다 지켰어!")
        }
        let missed = stats
            .map { ($0, $0.days.filter { $0.status == .missed }.count) }
            .filter { $0.1 >= 2 }
            .max { $0.1 < $1.1 }
        if let (stat, count) = missed {
            return String(localized: "「\(stat.title)」는 이번 주 \(count)번 빠졌어. 다음 주엔 하루만 더 해 보자")
        }
        return nil
    }
}
