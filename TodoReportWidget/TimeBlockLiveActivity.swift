import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// 블록 진행 표시 — 잠금화면·다이내믹 아일랜드·스탠바이.
/// 위: 앱 아이콘 | 이름 / 시간 범위. 아래: 비어서 시작해 끝 시각에 꽉 차는 바 + 오른쪽에 남은 시간 「12:34」.
/// 바·남은 시간은 iOS가 시각에 맞춰 그려서 앱이 꺼져 있어도 움직인다.
/// 끝 시각이 지나면(`isStale`) 남은 시간 자리에 블록 길이 「30분 ✓」 — 앱 없이도 iOS가 바꿔 그림
/// (2026-12-14 니나: 집중 알약 없앰, 숫자는 남은 시간 — 바가 이미 진행 정도를 보여 주므로 「언제 끝나?」에 답하게)
///
/// ⚠️ 타이머 글자(`Text(timerInterval:)`)는 원하는 폭이 끝없이 크다. `.fixedSize()`를 붙이면 위젯이 멈추고,
/// 폭을 안 정하면 옆 자리를 다 차지한다 → 항상 `.frame(width:)`로 폭을 숫자로 정할 것 (2026-12-13 미리보기 크래시)
struct TimeBlockLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimeBlockActivityAttributes.self) { context in
            TimeBlockLiveActivityView(state: context.state, isStale: context.isStale)
                .activitySystemActionForegroundColor(Color.nockOrange)
                // 탭하면 앱의 타임블록 탭 (오늘·지금 시각). 끝난(✓) 표시는 이때 내림
                .widgetURL(TimeBlockActivityFormat.openURL)
        } dynamicIsland: { context in
            let state = context.state
            let isStale = context.isStale
            return DynamicIsland {
                // 아이콘과 두 줄을 한 영역에 같이 — 왼쪽 영역은 카메라 옆(위쪽)에 놓여서 가운데 영역 두 줄과 높이가 어긋났음 (니나 2026-12-13)
                DynamicIslandExpandedRegion(.center) {
                    HStack(alignment: .center, spacing: 12) {
                        TimeBlockActivityIcon(size: TimeBlockActivityIcon.largeSize)
                        TimeBlockTitleBlock(state: state)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    TimeBlockProgressRow(isStale: isStale, state: state)
                        .padding(.horizontal, 4)
                        .padding(.top, 4)
                }
            } compactLeading: {
                TimeBlockActivityIcon(size: TimeBlockActivityIcon.smallSize)
            } compactTrailing: {
                // 남은 시간 (끝나면 ✓) — 잠금화면과 같게 (니나 2026-12-14)
                if isStale {
                    TimeBlockDoneMark()
                } else {
                    TimeBlockCompactRemainingTimer(state: state)
                        .font(.caption.weight(.semibold).monospacedDigit())
                }
            } minimal: {
                if isStale {
                    TimeBlockDoneMark()
                } else {
                    TimeBlockProgressRing(state: state)
                }
            }
            .keylineTint(Color.nockOrange)
            .widgetURL(TimeBlockActivityFormat.openURL)
        }
        // 스탠바이(충전 중 가로)에서는 잠금화면 표시가 화면을 채운다 — 같은 배치가 늘어나도 맞게 그림
        .supplementalActivityFamilies([.medium])
    }
}

/// 잠금화면·스탠바이 화면
private struct TimeBlockLiveActivityView: View {
    let state: TimeBlockActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 12) {
                TimeBlockActivityIcon(size: TimeBlockActivityIcon.largeSize)
                TimeBlockTitleBlock(state: state)
            }
            TimeBlockProgressRow(isStale: isStale, state: state)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
    }
}

/// 이름 / 시간 범위 (두 줄)
private struct TimeBlockTitleBlock: View {
    let state: TimeBlockActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(state.title)
                .font(.headline)
                .lineLimit(1)
            Text(verbatim: TimeBlockActivityFormat.timeRange(state))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }
}

/// 남은 시간 「53:12」(1시간 넘으면 「1:05:12」) — 아일랜드 작은 모양용 (자리가 좁아서 caption).
/// 줄어들어 끝 시각에 0:00. 폭을 숫자로 정함 (위 ⚠️)
private struct TimeBlockCompactRemainingTimer: View {
    let state: TimeBlockActivityAttributes.ContentState

    var body: some View {
        Text(timerInterval: state.startDate...state.endDate, countsDown: true, showsHours: true)
            .multilineTextAlignment(.trailing)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(width: width, alignment: .trailing)
    }

    /// 숫자 칸 수에 맞춘 폭 — 「53:12」 / 「1:05:12」
    private var width: CGFloat {
        state.endDate.timeIntervalSince(state.startDate) >= 3600 ? 50 : 38
    }
}

/// 집중 바 + 오른쪽 남은 시간, 끝나면 블록 길이 + ✓ (잠금화면·다이내믹 아일랜드 펼침 공용)
private struct TimeBlockProgressRow: View {
    let isStale: Bool
    let state: TimeBlockActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 10) {
            TimeBlockProgressBar(state: state)
            Group {
                if isStale {
                    HStack(spacing: 4) {
                        Text(verbatim: TimeBlockActivityFormat.durationText(state))
                            .lineLimit(1)
                        TimeBlockDoneMark()
                    }
                } else {
                    TimeBlockRemainingTimer(state: state)
                }
            }
            .font(.subheadline.monospacedDigit())
            .foregroundStyle(Color.primary.opacity(0.75))
        }
    }
}

/// 남은 시간 「12:34」(1시간 넘으면 「1:05:12」) — 줄어들어 끝 시각에 0:00. 폭을 숫자로 정함 (위 ⚠️)
private struct TimeBlockRemainingTimer: View {
    let state: TimeBlockActivityAttributes.ContentState

    var body: some View {
        Text(timerInterval: state.startDate...state.endDate, countsDown: true, showsHours: true)
            .multilineTextAlignment(.trailing)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
            .frame(width: width, alignment: .trailing)
    }

    /// 숫자 칸 수에 맞춘 폭 (subheadline) — 「53:12」 / 「1:05:12」
    private var width: CGFloat {
        state.endDate.timeIntervalSince(state.startDate) >= 3600 ? 62 : 46
    }
}

/// [시작] [끝] — 2026-12-11 니나 결정으로 화면에서 뺌 (시작·끝은 앱 블록 팝업 「지금 시작」·「지금 끝내기」로).
/// 다시 넣을 수 있게 남겨 둠 (버튼 동작 `TimeBlockStartIntent`·`TimeBlockFinishIntent`도 그대로)
private struct TimeBlockActionButtons: View {
    let blockId: String
    let showsStart: Bool

    var body: some View {
        HStack(spacing: 8) {
            if showsStart {
                Button(intent: TimeBlockStartIntent(blockId: blockId)) {
                    TimeBlockActionIcon(systemName: "play.fill")
                }
                .buttonStyle(.plain)
                // 「시작」 키는 다른 곳에서 Starts로 번역돼 있어서 버튼용 키를 따로 둠
                .accessibilityLabel(Text(String(localized: "liveActivity.startButton", defaultValue: "시작")))
            }
            Button(intent: TimeBlockFinishIntent(blockId: blockId)) {
                TimeBlockActionIcon(systemName: "checkmark")
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("끝"))
        }
    }
}

private struct TimeBlockActionIcon: View {
    let systemName: String

    var body: some View {
        Image(systemName: systemName)
            .font(.caption.weight(.semibold))
            .foregroundStyle(.secondary)
            .frame(width: 28, height: 28)
            .background(Circle().fill(Color.secondary.opacity(0.15)))
            .overlay(Circle().strokeBorder(Color.secondary.opacity(0.5), lineWidth: 1))
            .contentShape(Circle())
    }
}

private enum TimeBlockActivityFormat {
    static let openURL = URL(string: "todoreport://timeblock")
    static func timeRange(_ state: TimeBlockActivityAttributes.ContentState) -> String {
        let start = state.startDate.formatted(date: .omitted, time: .shortened)
        let end = state.endDate.formatted(date: .omitted, time: .shortened)
        return "\(start) – \(end)"
    }

    /// 블록 길이 「1시간 30분」 / 「45분」 (en 「1 hr, 30 min」) — 끝난 뒤 바 오른쪽
    static func durationText(_ state: TimeBlockActivityAttributes.ContentState) -> String {
        let minutes = max(1, Int((state.endDate.timeIntervalSince(state.startDate) / 60).rounded()))
        return minutesText(minutes)
    }

    private static func minutesText(_ minutes: Int) -> String {
        Duration.seconds(minutes * 60).formatted(.units(allowed: [.hours, .minutes], width: .abbreviated))
    }
}

/// 앱 아이콘 — 흰 테두리 스티커형(배경 투명) (묶음도 같은 아이콘 — 묶음인지는 묶음 이름으로, 니나 2026-12-10)
private struct TimeBlockActivityIcon: View {
    /// 잠금화면·아일랜드 펼침 (이름·시간 두 줄 높이)
    static let largeSize: CGFloat = 40
    /// 아일랜드 작은 모양
    static let smallSize: CGFloat = 22

    let size: CGFloat

    var body: some View {
        Image("LiveActivityAppIcon")
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

/// 끝 표시 ✓ — 진행 중엔 흐리게(바가 어디서 끝나는지), 끝나면 진하게
private struct TimeBlockDoneMark: View {
    var isActive = true

    var body: some View {
        Image(systemName: "checkmark")
            .font(.footnote.weight(.bold))
            // 흐린 ✓는 .tertiary가 검은 화면에서 거의 안 보여 한 단계 진하게 (니나 2026-12-13)
            .foregroundStyle(isActive ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
            .accessibilityLabel(Text("끝"))
            .accessibilityHidden(!isActive)
    }
}

/// 집중 바 — 비어서 시작해 끝 시각에 꽉 찬다. 색은 글자색(다크 = 흰색, 라이트 = 검정) — 라이트 모드 흰 배경에서도 보이게
private struct TimeBlockProgressBar: View {
    let state: TimeBlockActivityAttributes.ContentState

    var body: some View {
        ProgressView(timerInterval: state.startDate...state.endDate, countsDown: false) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.linear)
        .tint(Color.primary)
    }
}

/// 다이내믹 아일랜드 가장 작은 모양 — 자리가 점 하나라 바 대신 채워지는 고리
private struct TimeBlockProgressRing: View {
    let state: TimeBlockActivityAttributes.ContentState

    var body: some View {
        ProgressView(timerInterval: state.startDate...state.endDate, countsDown: false) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.circular)
        .tint(Color.nockOrange)
    }
}

// MARK: - 미리보기 (Xcode 캔버스에서 잠금화면·다이내믹 아일랜드 모양 확인용)

#if DEBUG
private extension TimeBlockActivityAttributes {
    static let preview = TimeBlockActivityAttributes(blockId: "preview")
}

private extension TimeBlockActivityAttributes.ContentState {
    /// 60분 블록 중 53분 지남
    static let running = TimeBlockActivityAttributes.ContentState(
        title: "메모 중심 독서",
        startDate: Date.now.addingTimeInterval(-53 * 60),
        endDate: Date.now.addingTimeInterval(7 * 60),
        isBundle: false,
        isStartConfirmed: nil
    )
    /// 방금 시작
    static let justStarted = TimeBlockActivityAttributes.ContentState(
        title: "아침 루틴",
        startDate: Date.now,
        endDate: Date.now.addingTimeInterval(30 * 60),
        isBundle: true,
        isStartConfirmed: nil
    )
}

#Preview("잠금화면", as: .content, using: TimeBlockActivityAttributes.preview) {
    TimeBlockLiveActivity()
} contentStates: {
    TimeBlockActivityAttributes.ContentState.running
    TimeBlockActivityAttributes.ContentState.justStarted
}

#Preview("아일랜드 펼침", as: .dynamicIsland(.expanded), using: TimeBlockActivityAttributes.preview) {
    TimeBlockLiveActivity()
} contentStates: {
    TimeBlockActivityAttributes.ContentState.running
}

#Preview("아일랜드 작은 모양", as: .dynamicIsland(.compact), using: TimeBlockActivityAttributes.preview) {
    TimeBlockLiveActivity()
} contentStates: {
    TimeBlockActivityAttributes.ContentState.running
}

#Preview("아일랜드 점", as: .dynamicIsland(.minimal), using: TimeBlockActivityAttributes.preview) {
    TimeBlockLiveActivity()
} contentStates: {
    TimeBlockActivityAttributes.ContentState.running
}
#endif
