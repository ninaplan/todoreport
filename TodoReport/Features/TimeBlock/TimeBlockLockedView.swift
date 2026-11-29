import SwiftUI

/// 무료 사용자용: 고정된 예시 블록을 흐리게 깔고, 그 위에 Pro 안내 카드.
/// 사용자 실제 데이터는 읽지 않는다.
struct TimeBlockLockedView: View {
    let onStart: () -> Void

    private static let sampleDay = Calendar.current.startOfDay(for: .now)

    private static let sampleEntries: [TimeBlockEntry] = [
        // 색은 앱 기본 카테고리 색 세트(노션)에서
        sample(id: "sample-1", title: String(localized: "집중 작업"), start: 9 * 60, end: 11 * 60, colorHex: "#487CA5", icon: "briefcase.fill", completed: true),
        sample(id: "sample-2", title: String(localized: "점심"), start: 12 * 60, end: 13 * 60, colorHex: nil, icon: nil, completed: false),
        sample(id: "sample-3", title: String(localized: "운동"), start: 13 * 60 + 30, end: 14 * 60 + 30, colorHex: "#548164", icon: "figure.run", completed: false),
        sample(id: "sample-4", title: String(localized: "공부"), start: 15 * 60, end: 17 * 60, colorHex: "#8A67AB", icon: "book.fill", completed: false)
    ]

    /// 예시에서 「진행 중」으로 보여줄 블록
    private static let sampleCurrentId = "sample-3"

    private static func sample(id: String, title: String, start: Int, end: Int, colorHex: String?, icon: String?, completed: Bool) -> TimeBlockEntry {
        TimeBlockEntry(
            block: TimeBlock(id: id, plannerId: nil, todoId: id, day: sampleDay, startMinute: start, endMinute: end, alarmEnabled: true),
            title: title,
            isCompleted: completed,
            categoryColorHex: colorHex,
            categoryIcon: icon
        )
    }

    private static func sampleStatus(_ entry: TimeBlockEntry) -> TimeBlockStatus {
        if entry.isCompleted { return .completed }
        return entry.id == sampleCurrentId ? .current : .planned
    }

    /// 예시는 8시~18시만 보여준다
    private static let visibleStartMinute = 8 * 60
    private static let visibleEndMinute = 18 * 60
    /// 예시의 「지금」 (운동 블록 가운데)
    private static let sampleNowMinute = 14 * 60
    private static var scale: CGFloat { TimeBlockLayout.pointsPerMinute }

    /// 실제 타임라인과 같은 계산 (보이는 시작 시각 = 맨 위)
    private static func y(_ minute: Int) -> CGFloat {
        TimeBlockLayout.verticalPadding + CGFloat(minute - visibleStartMinute) * scale
    }

    private static var weekDays: [Date] {
        let calendar = AppCalendar.localized
        guard let interval = calendar.dateInterval(of: .weekOfYear, for: sampleDay) else { return [sampleDay] }
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: interval.start) }
    }

    var body: some View {
        ZStack {
            samplePreview
                .opacity(0.4)
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            lockCard
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// 실제 타임블록 화면과 같은 모양: 위 날짜·주간 줄 + 시각 눈금·30분 점선 + 세로 레일·시작 점 + 블록(카테고리 색) + 지금 점
    private var samplePreview: some View {
        let height = CGFloat(Self.visibleEndMinute - Self.visibleStartMinute) * Self.scale + TimeBlockLayout.verticalPadding * 2
        // 실제 화면처럼 스크롤 뷰 위쪽 막대(safeAreaBar)에 날짜·주간 줄 → 플래너 이름·메뉴 아래에 놓인다
        return ScrollView {
            ZStack(alignment: .topLeading) {
                hourGrid
                rail
                ForEach(Self.sampleEntries) { entry in
                    TimeBlockCardView(
                        entry: entry,
                        status: Self.sampleStatus(entry),
                        displayStartMinute: entry.block.startMinute,
                        displayEndMinute: entry.block.endMinute,
                        now: TimeBlockLayout.date(day: Self.sampleDay, minute: Self.sampleNowMinute),
                        usesCategoryColor: true,
                        isInteractive: false
                    )
                    .padding(.leading, TimeBlockLayout.blockLeading)
                    .padding(.trailing, TimeBlockLayout.blockTrailingPadding)
                    .offset(y: Self.y(entry.block.startMinute) + TimeBlockLayout.blockGap / 2)
                }
                TimeBlockNowDot(dotSize: 9, ringWidth: 8)
                    .offset(x: TimeBlockLayout.railX - 4.5, y: Self.y(Self.sampleNowMinute) - 4.5)
            }
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .frame(height: height, alignment: .topLeading)
        }
        .safeAreaBar(edge: .top, spacing: 0) {
            TimeBlockWeekHeader(
                selectedDate: Self.sampleDay,
                today: Self.sampleDay,
                weekDays: Self.weekDays,
                onSelect: { _ in },
                onShiftWeeks: { _ in },
                onToday: {}
            )
        }
        .scrollEdgeEffectStyle(.hard, for: .top)
        .scrollDisabled(true)
    }

    private var hourGrid: some View {
        let hours = Array((Self.visibleStartMinute / 60)...(Self.visibleEndMinute / 60))
        return ZStack(alignment: .topLeading) {
            ForEach(hours, id: \.self) { hour in
                HStack(spacing: 0) {
                    TimeBlockHourLabel(hour: hour)
                        .frame(width: TimeBlockLayout.labelColumnWidth - 8, alignment: .trailing)
                        .padding(.trailing, 8)
                    Rectangle()
                        .fill(Color(.separator))
                        .frame(height: 0.5)
                }
                .frame(height: 20)
                .offset(y: Self.y(hour * 60) - 10)
                if hour < hours.last ?? hour {
                    SampleDashLine()
                        .stroke(Color(.separator).opacity(0.6), style: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .frame(height: 0.5)
                        .padding(.leading, TimeBlockLayout.labelColumnWidth)
                        .offset(y: Self.y(hour * 60 + 30))
                }
            }
        }
    }

    /// 세로 줄 + 블록 시작 빈 원 (진행 중 블록은 지금 점이 대신함)
    private var rail: some View {
        let accent = AppTheme.shared.accent
        return ZStack(alignment: .topLeading) {
            Rectangle()
                .fill(accent.opacity(0.18))
                .frame(width: 1.5, height: CGFloat(Self.visibleEndMinute - Self.visibleStartMinute) * Self.scale)
                .offset(x: TimeBlockLayout.railX - 0.75, y: TimeBlockLayout.verticalPadding)
            ForEach(Self.sampleEntries.filter { $0.id != Self.sampleCurrentId }) { entry in
                Circle()
                    .fill(Color(.systemGroupedBackground))
                    .overlay(Circle().stroke(accent, lineWidth: 1.5))
                    .frame(width: 9, height: 9)
                    .offset(x: TimeBlockLayout.railX - 4.5, y: Self.y(entry.block.startMinute) - 4.5)
            }
        }
    }

    private var lockCard: some View {
        VStack(spacing: 8) {
            Image(systemName: "lock.fill")
                .font(.system(size: 22))
                .foregroundStyle(AppTheme.shared.accent)
            Text("하루를 시간으로 계획하기")
                .font(.headline)
                .multilineTextAlignment(.center)
            Text("할 일을 시간 블록에 넣고, 계획대로 했는지 한눈에 확인해요. 타임블록은 Pro 기능이에요.")
                .font(.subheadline)
                .foregroundStyle(Color(.secondaryLabel))
                .multilineTextAlignment(.center)
            Button(action: onStart) {
                Text("Pro 시작하기")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
            }
            .buttonStyle(.borderedProminent)
            .tint(AppTheme.shared.accent)
            .padding(.top, 6)
        }
        .padding(20)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// 30분 점선 (예시용)
private struct SampleDashLine: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.midY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        return path
    }
}
