import SwiftUI

/// 월간 「이달에 해낸 것」: 끝낸 할 일 수 · 가장 빛난 날 · 드디어 해냈어!(2번 이상 미루다 끝낸 일)
struct MonthlyDoneCard: View {
    let achievements: MonthAchievements
    /// 이달에 끝낸 할 일 (「모아보기」 창)
    let completedTodos: [ReportTodoEntry]
    let onOpenDay: (Date) -> Void
    /// 할 일로 이동 (id, 날짜)
    let onOpenTodo: (String, Date) -> Void

    @State private var showsAllFinally = false
    @State private var showsCompletedList = false

    private static let finallyPreviewCount = 3
    private var ratingStyle: RatingStyle { .current }
    private var ratingName: String { RatingLabel.title(RatingLabel.current) }
    private var accent: Color { AppTheme.shared.accent }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("이달에 해낸 것")
                .font(.subheadline.bold())  // 다른 리포트 카드 제목과 같게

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
        .sheet(isPresented: $showsCompletedList) {
            CompletedTodosSheet(todos: completedTodos) { todo in
                showsCompletedList = false
                onOpenTodo(todo.id, todo.date)
            }
            .presentationDetents([.large])
            .presentationDragIndicator(.visible)
        }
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
                Spacer(minLength: 8)
                Button {
                    showsCompletedList = true
                } label: {
                    Text("모아보기 ›")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("끝낸 할 일 모아보기"))
            }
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
                BestDayCalendarBadge(day: Calendar.current.component(.day, from: day.date))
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
                    .foregroundStyle(.secondary)
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func finallyRow(_ entry: FinallyDoneEntry) -> some View {
        Button {
            onOpenTodo(entry.id, entry.date)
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
                    .font(.footnote)
                    .foregroundStyle(Color.primary.opacity(0.75))
            }
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// 「모아보기」: 이달에 끝낸 할 일을 날짜별로 (최근 날짜 먼저). 줄을 누르면 투두 탭 그 할 일로
private struct CompletedTodosSheet: View {
    let todos: [ReportTodoEntry]
    let onSelect: (ReportTodoEntry) -> Void

    @Environment(\.dismiss) private var dismiss

    private var sections: [(day: Date, items: [ReportTodoEntry])] {
        let calendar = Calendar.current
        let grouped = Dictionary(grouping: todos) { calendar.startOfDay(for: $0.date) }
        return grouped
            .map { (day: $0.key, items: $0.value) }
            .sorted { $0.day > $1.day }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(sections, id: \.day) { section in
                    Section {
                        ForEach(section.items) { todo in
                            Button {
                                onSelect(todo)
                            } label: {
                                HStack(spacing: 10) {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(AppTheme.shared.accent.opacity(0.55))
                                    Text(todo.title)
                                        .foregroundStyle(.primary)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    } header: {
                        HStack {
                            Text(section.day, format: .dateTime.month().day().weekday(.abbreviated))
                            Spacer()
                            Text("\(section.items.count)개")
                        }
                    }
                }
            }
            .navigationTitle(Text("끝낸 할 일 \(todos.count)개"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
    }
}

/// 가장 빛난 날 날짜 표시 — 선으로 그린 작은 달력 모양 (윗줄 + 날짜)
private struct BestDayCalendarBadge: View {
    let day: Int

    private enum Layout {
        static let width: CGFloat = 42
        static let height: CGFloat = 44
        static let cornerRadius: CGFloat = 9
        static let lineWidth: CGFloat = 1.5
        static let headerHeight: CGFloat = 10
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: Layout.cornerRadius, style: .continuous)
        Text(verbatim: "\(day)")
            .font(.subheadline.weight(.bold))
            .foregroundStyle(.primary)
            .padding(.top, Layout.headerHeight)
            .frame(width: Layout.width, height: Layout.height)
            .overlay(alignment: .top) {
                Rectangle()
                    .fill(Color.primary)
                    .frame(height: Layout.lineWidth)
                    .padding(.top, Layout.headerHeight)
            }
            .overlay { shape.strokeBorder(Color.primary, lineWidth: Layout.lineWidth) }
            .accessibilityHidden(true)
    }
}
