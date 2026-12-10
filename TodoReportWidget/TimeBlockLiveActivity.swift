import ActivityKit
import SwiftUI
import WidgetKit

/// 블록 진행 표시 — 잠금화면·다이내믹 아일랜드·스탠바이.
/// 남은 시간과 고리는 iOS가 시각에 맞춰 그려서, 앱이 꺼져 있어도 줄어든다
struct TimeBlockLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimeBlockActivityAttributes.self) { context in
            TimeBlockLiveActivityView(state: context.state, isStale: context.isStale)
                .activitySystemActionForegroundColor(Color.nockOrange)
                // 탭하면 앱의 타임블록 탭 (오늘·지금 시각)
                .widgetURL(TimeBlockActivityFormat.openURL)
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    TimeBlockProgressRing(state: state)
                        .frame(width: 36, height: 36)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    TimeBlockRemainingText(state: state, isStale: context.isStale)
                        .font(.title3.weight(.semibold).monospacedDigit())
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(state.title)
                        .font(.headline)
                        .lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(verbatim: TimeBlockActivityFormat.timeRange(state))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                TimeBlockActivityIcon()
            } compactTrailing: {
                TimeBlockRemainingText(state: state, isStale: context.isStale)
                    .font(.caption.weight(.semibold).monospacedDigit())
                    .frame(maxWidth: 52)
            } minimal: {
                TimeBlockProgressRing(state: state)
            }
            .keylineTint(Color.nockOrange)
            .widgetURL(TimeBlockActivityFormat.openURL)
        }
        // 스탠바이(충전 중 가로)에서는 잠금화면 표시가 화면을 채운다 — 같은 배치가 늘어나도 맞게 그림
        .supplementalActivityFamilies([.medium])
    }
}

/// 잠금화면·스탠바이 화면 — 포모도로 타이머 모양.
/// 왼쪽 고리가 남은 시간만큼 줄어들고 안에 남은 시간, 오른쪽에 이름과 시간 범위.
/// 고리는 iOS 기본 진행 표시라 앱이 꺼져 있어도 시각에 맞춰 줄어든다 (색·크기만 정할 수 있음)
private struct TimeBlockLiveActivityView: View {
    let state: TimeBlockActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 16) {
            ZStack {
                TimeBlockProgressRing(state: state)
                if !isStale {
                    TimeBlockMinutesLeftText(state: state)
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .multilineTextAlignment(.center)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                        .padding(.horizontal, 8)
                }
            }
            .frame(width: 60, height: 60)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    TimeBlockActivityIcon()
                    Text(state.title)
                        .font(.headline)
                        .lineLimit(2)
                }
                Text(verbatim: TimeBlockActivityFormat.timeRange(state))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                if isStale {
                    Text("끝날 시간이에요")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.nockOrange)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(16)
    }
}

private enum TimeBlockActivityFormat {
    static let openURL = URL(string: "todoreport://timeblock")
    static func timeRange(_ state: TimeBlockActivityAttributes.ContentState) -> String {
        let start = state.startDate.formatted(date: .omitted, time: .shortened)
        let end = state.endDate.formatted(date: .omitted, time: .shortened)
        return "\(start) – \(end)"
    }
}

/// 앱 아이콘 — 흰 테두리 스티커형(배경 투명) (묶음도 같은 아이콘 — 묶음인지는 묶음 이름으로, 니나 2026-12-10)
private struct TimeBlockActivityIcon: View {
    var body: some View {
        Image("LiveActivityAppIcon")
            .resizable()
            .scaledToFit()
            .frame(width: 22, height: 22)
            .accessibilityHidden(true)
    }
}

/// 남은 시간을 분 단위로 (「24분」, 「1시간 5분」).
/// 끝 시각까지의 차이라 기본은 앞에 −가 붙어서 `sign: .never`로 뺀다.
/// iOS가 시각에 맞춰 바꿔 주므로 앱이 꺼져 있어도 줄어든다
private struct TimeBlockMinutesLeftText: View {
    let state: TimeBlockActivityAttributes.ContentState

    var body: some View {
        Text(
            .currentDate,
            format: .offset(to: state.endDate, allowedFields: [.hour, .minute], maxFieldCount: 2, sign: .never)
        )
    }
}

/// 남은 시간 (끝 시각이 지나면 「끝날 시간이에요」)
private struct TimeBlockRemainingText: View {
    let state: TimeBlockActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        if isStale {
            Text("끝날 시간이에요")
                .foregroundStyle(Color.nockOrange)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        } else {
            TimeBlockMinutesLeftText(state: state)
                .multilineTextAlignment(.trailing)
                .lineLimit(1)
                .frame(maxWidth: 120, alignment: .trailing)
        }
    }
}

private struct TimeBlockProgressRing: View {
    let state: TimeBlockActivityAttributes.ContentState

    var body: some View {
        ProgressView(timerInterval: state.startDate...state.endDate, countsDown: true) {
            EmptyView()
        } currentValueLabel: {
            EmptyView()
        }
        .progressViewStyle(.circular)
        .tint(Color.nockOrange)
    }
}
