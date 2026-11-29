import SwiftUI

/// 리포트 「카테고리」(주간·월간): 완료율(원형 링) | 시간(타임블록 실제·계획, Pro). 기본 완료율 — 무료·Pro 첫 화면이 같게
struct CategoryCard: View {
    enum Mode: Hashable { case completion, time }

    let stats: [CategoryStat]
    let timeUsage: TimeBlockUsageSummary
    /// 시간 보기 잠금 (무료)
    let isTimeLocked: Bool
    let onUpgrade: () -> Void

    @State private var mode: Mode = .completion

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("카테고리")
                    .font(.subheadline.bold())
                Spacer()
                Picker("보기", selection: $mode) {
                    Text("완료율").tag(Mode.completion)
                    Text("시간").tag(Mode.time)
                }
                .pickerStyle(.segmented)
                .fixedSize()
            }

            ZStack {
                Group {
                    switch mode {
                    case .completion: completionView
                    case .time: timeView
                    }
                }
                .id(mode)
                .transition(.push(from: mode == .time ? .trailing : .leading))
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .clipped()
            .animation(.snappy(duration: 0.3), value: mode)
            // 옆으로 쓸어 완료율 ↔ 시간 (한 달 한눈에 보기와 같은 기준)
            .simultaneousGesture(
                DragGesture(minimumDistance: 30)
                    .onEnded { value in
                        let dx = value.translation.width
                        guard abs(dx) > 60, abs(dx) > abs(value.translation.height) * 2 else { return }
                        if dx < 0, mode == .completion { mode = .time }
                        if dx > 0, mode == .time { mode = .completion }
                    }
            )
            .sensoryFeedback(.selection, trigger: mode)
        }
        .padding(16)
        .reportCard()
    }

    // MARK: - 완료율

    @ViewBuilder
    private var completionView: some View {
        if stats.isEmpty {
            emptyText("카테고리를 추가하면 완료율을 확인할 수 있습니다.")
        } else {
            CategoryRingGrid(stats: stats)
        }
    }

    // MARK: - 시간

    @ViewBuilder
    private var timeView: some View {
        if isTimeLocked {
            VStack(alignment: .leading, spacing: 12) {
                VStack(spacing: 12) {
                    exampleRow(name: String(localized: "공부"), color: .blue, actual: 0.9, planned: 0.8)
                    exampleRow(name: String(localized: "운동"), color: .green, actual: 0.35, planned: 0.45)
                }
                .opacity(0.35)
                .accessibilityHidden(true)
                Button(action: onUpgrade) {
                    Text("타임블록으로 쓴 시간 보기 · Pro ›")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(AppTheme.shared.accent)
                }
                .buttonStyle(.plain)
            }
        } else if timeUsage.categories.isEmpty {
            emptyText("타임블록에서 시간 블록을 만들고 완료하면 여기에 모입니다.")
        } else {
            let maxMinutes = max(timeUsage.categories.map { max($0.completedMinutes, $0.plannedMinutes) }.max() ?? 1, 1)
            VStack(spacing: 14) {
                ForEach(timeUsage.categories) { category in
                    timeRow(category, maxMinutes: maxMinutes)
                }
                HStack(spacing: 12) {
                    // 색 막대 = 실제(카테고리 색), 회색 막대 = 계획
                    legendItem(Color(.systemGray4), "계획")
                    Spacer()
                }
                .font(.caption2)
                .foregroundStyle(.secondary)
            }
        }
    }

    /// 이름 · 「실제 / 계획」 + 계획(회색) 위에 실제(카테고리 색) 겹친 막대
    private func timeRow(_ category: TimeBlockUsageSummary.CategoryUsage, maxMinutes: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle().fill(Color(hex: category.colorHex)).frame(width: 8, height: 8)
                Text(category.name)
                    .font(.subheadline)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(TimeUsageCard.durationText(category.completedMinutes))
                    .font(.subheadline)
                    .monospacedDigit()
                Text(verbatim: "/")
                    .font(.caption)
                    .foregroundStyle(.tertiary)
                Text(String(localized: "계획 \(TimeUsageCard.durationText(category.plannedMinutes))"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            .lineLimit(1)
            overlapBar(
                actual: Double(category.completedMinutes) / Double(maxMinutes),
                planned: Double(category.plannedMinutes) / Double(maxMinutes),
                color: Color(hex: category.colorHex)
            )
        }
        .accessibilityElement(children: .combine)
    }

    private func overlapBar(actual: Double, planned: Double, color: Color) -> some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color(.systemGray6))
                Capsule().fill(Color(.systemGray4)).frame(width: geo.size.width * min(planned, 1))
                Capsule().fill(color).frame(width: geo.size.width * min(actual, 1))
            }
        }
        .frame(height: 8)
    }

    private func exampleRow(name: String, color: Color, actual: Double, planned: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle().fill(color).frame(width: 8, height: 8)
                Text(name).font(.subheadline)
                Spacer()
            }
            overlapBar(actual: actual, planned: planned, color: color)
        }
    }

    private func legendItem(_ color: Color, _ title: LocalizedStringKey) -> some View {
        HStack(spacing: 4) {
            Capsule().fill(color).frame(width: 12, height: 6)
            Text(title)
        }
    }

    private func emptyText(_ key: LocalizedStringKey) -> some View {
        Text(key)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 8)
    }
}
