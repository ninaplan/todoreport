import ActivityKit
import AppIntents
import SwiftUI
import WidgetKit

/// 블록 진행 표시 — 잠금화면·다이내믹 아일랜드·스탠바이.
/// 남은 시간과 고리는 iOS가 시각에 맞춰 그려서, 앱이 꺼져 있어도 줄어든다
struct TimeBlockLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: TimeBlockActivityAttributes.self) { context in
            TimeBlockLiveActivityView(state: context.state, isStale: context.isStale, blockId: context.attributes.blockId)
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
                    // 끝 시각이 지나면 비움 — 안내 문장은 아래 시간 줄 밑에 (좁은 자리에 긴 글을 안 넣으려고)
                    if !context.isStale {
                        TimeBlockRemainingText(state: state, isStale: false)
                            .font(.title3.weight(.semibold).monospacedDigit())
                            .padding(.trailing, 4)
                    }
                }
                // 이름·시간 범위·끝 안내를 가운데에 한 덩어리로 (니나 2026-12-11 — 이름만 가운데, 시간은 왼쪽이라 따로 놀았음)
                DynamicIslandExpandedRegion(.center) {
                    Text(state.title)
                        .font(.headline)
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .center)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .center, spacing: 2) {
                        Text(verbatim: TimeBlockActivityFormat.timeRange(state))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        if context.isStale {
                            TimeBlockOverText()
                        }
                    }
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, alignment: .center)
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
    let blockId: String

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
                    .lineLimit(1)
                if isStale {
                    TimeBlockOverText()
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(16)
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

/// 남은 시간을 분 단위로(올림). 시작~끝 구간 안에서 거꾸로 세는 타이머.
/// 표시는 블록이 시작된 뒤에만 뜨므로 보통 시작 전 모양은 안 보인다.
/// iOS가 시각에 맞춰 바꿔 주므로 앱이 꺼져 있어도 줄어든다
private struct TimeBlockMinutesLeftText: View {
    let state: TimeBlockActivityAttributes.ContentState

    var body: some View {
        Text(
            .currentDate,
            // 분 아래는 버려지므로 끝을 59초 늦춰 세어 사실상 올림 — 남은 1~60초 = 「1분」 (니나 2026-12-11, 47:00에 「0분」으로 보였음).
            // 고리는 정확한 끝 시각 그대로
            format: .timer(countingDownIn: state.startDate..<state.endDate.addingTimeInterval(59), maxPrecision: .seconds(60))
        )
    }
}

/// 끝 시각이 지났는데 표시가 남아 있을 때 (앱이 잠들어 있어 표시를 못 내림 — 앱을 열면 사라짐).
/// 잠금화면·다이내믹 아일랜드 펼침에서 시간 줄 아래 (니나 2026-12-11)
private struct TimeBlockOverText: View {
    var body: some View {
        Text("계획한 시간이 끝났어요")
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Color.nockOrange)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

/// 남은 시간 (끝 시각이 지나면 「끝」 — 다이내믹 아일랜드 작은 모양은 자리가 52pt라 짧게)
private struct TimeBlockRemainingText: View {
    let state: TimeBlockActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        if isStale {
            Text("끝")
                .foregroundStyle(Color.nockOrange)
                .lineLimit(1)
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
