import SwiftUI

/// 월간 「이달에 해낸 것」: 끝낸 할 일 수 · 가장 빛난 날 · 드디어 해냈어!(2번 이상 미루다 끝낸 일)
struct MonthlyDoneCard: View {
    let achievements: MonthAchievements
    let onOpenDay: (Date) -> Void
    let onOpenTodo: (FinallyDoneEntry) -> Void

    @State private var showsAllFinally = false

    private static let finallyPreviewCount = 3
    private var ratingStyle: RatingStyle { .current }
    private var ratingName: String { RatingLabel.title(RatingLabel.current) }
    private var accent: Color { AppTheme.shared.accent }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("이달에 해낸 것")
                .font(.headline)

            doneCount

            if let best = achievements.bestDay {
                bestDayRow(best)
            }

            if !achievements.finallyDone.isEmpty {
                finallySection
            }
        }
        .padding(16)
        .reportCard()
    }

    // MARK: - 끝낸 수

    @ViewBuilder
    private var doneCount: some View {
        if achievements.doneCount > 0 {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(verbatim: "\(achievements.doneCount)")
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                Text("개 할 일을 끝냈어")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        } else {
            Text("이번 달은 아직 끝낸 할 일이 없어")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - 가장 빛난 날

    private func bestDayRow(_ day: MonthDayRecord) -> some View {
        Button {
            onOpenDay(day.date)
        } label: {
            HStack(spacing: 12) {
                Text(verbatim: "\(Calendar.current.component(.day, from: day.date))")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                    .frame(width: 42, height: 42)
                    .background(accent, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                VStack(alignment: .leading, spacing: 3) {
                    Text("가장 빛난 날")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(day.date, format: .dateTime.month().day().weekday(.abbreviated))
                        .font(.subheadline.weight(.bold))
                    bestDayLine(day)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(12)
            .background(Color(.tertiarySystemFill).opacity(0.5), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    /// 「⭐⭐⭐⭐ · 완료율 100% · 8개 끝냄」
    private func bestDayLine(_ day: MonthDayRecord) -> some View {
        HStack(spacing: 6) {
            if day.rating > 0 {
                HStack(spacing: 1) {
                    ForEach(0..<day.rating, id: \.self) { _ in
                        RatingSymbol(style: ratingStyle, filled: true, size: 12)
                    }
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: "\(ratingName) \(day.rating)"))
                Text(verbatim: "·").foregroundStyle(.tertiary)
            }
            Text("완료율 \(day.completionRate.formatted(.percent.precision(.fractionLength(0))))")
            Text(verbatim: "·").foregroundStyle(.tertiary)
            Text("\(day.completed)개 끝냄")
        }
        .font(.footnote)
        .foregroundStyle(Color.primary.opacity(0.75))
        .lineLimit(1)
        .minimumScaleFactor(0.8)
    }

    // MARK: - 드디어 해냈어!

    private var finallySection: some View {
        let items = achievements.finallyDone
        let visible = showsAllFinally ? items : Array(items.prefix(Self.finallyPreviewCount))
        let hiddenCount = items.count - Self.finallyPreviewCount

        return VStack(alignment: .leading, spacing: 4) {
            Text("드디어 해냈어!")
                .font(.subheadline.weight(.bold))
            VStack(spacing: 0) {
                ForEach(visible) { entry in
                    finallyRow(entry)
                    if entry.id != visible.last?.id {
                        Divider()
                    }
                }
            }
            if hiddenCount > 0 {
                Button {
                    withAnimation(.snappy) { showsAllFinally.toggle() }
                } label: {
                    Group {
                        if showsAllFinally {
                            Text("접기")
                        } else {
                            Text("\(hiddenCount)개 더 보기 ›")
                        }
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(accent)
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func finallyRow(_ entry: FinallyDoneEntry) -> some View {
        Button {
            onOpenTodo(entry)
        } label: {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.body)
                    .foregroundStyle(accent.opacity(0.55))
                Text(entry.title)
                    .font(.subheadline.weight(.medium))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Text("\(entry.postponeCount)번 미루다 끝냄")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(accent)
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
