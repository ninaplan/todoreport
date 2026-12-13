import ActivityKit
import Foundation

/// 블록 진행 표시(Live Activity)를 예약·갱신·끝낸다. Pro 전용, 기본 켜짐(⋯ 메뉴 「잠금화면에 블록 표시」).
/// - 블록 중 **가장 가까운 2개**(진행 중 + 다음)만 맡는다 (블록 알림 설정과 상관없음).
///   한 앱이 동시에 가질 수 있는 표시 수가 정해져 있고 예약한 것도 들어가서 (넘으면 `targetMaximumExceeded`)
/// - 알림과 따로 움직이고 **소리·배너 없이** 뜬다. 시작·끝 알림은 `TimeBlockNotificationManager`가 블록 설정대로 따로 보낸다 (니나 2026-12-11)
/// - 실제 진행 중에만 보인다: 다음 블록은 시작 시각에 뜨도록 예약하고, 떠 있던 블록의 시작이 미래로 바뀌면 내리고 다시 예약한다
/// - 끝내기·고치기·예약은 한 줄로 차례대로 처리한다 (끝내기가 끝나기 전에 예약하면 자리가 모자람)
final class TimeBlockLiveActivityManager {
    static let shared = TimeBlockLiveActivityManager()
    private init() {}

    typealias Attributes = TimeBlockActivityAttributes

    static let enabledKey = "timeBlockLiveActivityEnabled"
    /// 앞으로 12시간 안에 시작하는 블록만 고른다
    private static let scheduleWindow: TimeInterval = 12 * 60 * 60
    /// 동시에 맡길 블록 수 (진행 중 + 다음)
    private static let maxActivities = 2
    // 끝난 블록 표시는 바로 내리지 않고 ✓로 남긴다 (니나 2026-12-13).
    // 표시를 탭해 앱에 들어오거나(`dismissFinished`) 다음 블록이 시작되면 내림.
    // 앱이 잠들어 있으면 iOS가 깨우지 않아, 다음 블록이 시작돼도 ✓ 표시가 그 아래 남았다가 앱을 열 때 정리된다
    /// 예약 시작 때 쓰는 무음 소리 (앱 번들의 `TimeBlockSilence.wav`)
    private static let silentSoundName = "TimeBlockSilence.wav"

    struct Plan {
        let blockId: String
        let title: String
        let start: Date
        let end: Date
        let isBundle: Bool
    }

    private enum Availability {
        case available
        case unavailable
        /// 구독 확인 전 — 지금 있는 표시를 건드리지 않는다
        case unknown
    }

    /// 블록별로 지금 보여 주기로 한 내용 (요청을 줄에 넣은 시점 기준 — 같은 내용을 두 번 요청하지 않게)
    private var desired: [String: Attributes.ContentState] = [:]
    /// 예약에 실패한 블록 (같은 실패를 되풀이하지 않게). 다음 전체 맞추기 때 다시 시도
    private var failedBlockIds: Set<String> = []
    /// 마지막으로 고른 블록. 바뀌면 전체를 다시 맞춘다 (새로 든 블록을 예약해야 해서)
    private var lastTargets: Set<String>?
    /// 끝내기·고치기·예약을 차례대로 처리하는 줄
    private var queue: Task<Void, Never>?
    /// 블록별 「시작 시각에 끝난 표시 정리」 예약 (앱이 살아 있는 동안만 동작 — 앱이 잠들면 깨어날 때 전체 맞추기로 정리)
    private var startTimers: [String: Task<Void, Never>] = [:]

    var isEnabled: Bool {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: Self.enabledKey) != nil else { return true }
        return defaults.bool(forKey: Self.enabledKey)
    }

    func setEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: Self.enabledKey)
    }

    private var availability: Availability {
        guard isEnabled, ActivityAuthorizationInfo().areActivitiesEnabled else { return .unavailable }
        switch SubscriptionManager.shared.proDisplayState {
        case .pro: return .available
        case .free: return .unavailable
        case .checking: return .unknown
        }
    }

    /// 전체 맞추기 전에 (앱 켤 때·앞으로 올 때·스위치) — 실패 기록을 지우고 다시 시도
    func beginFullResync() {
        failedBlockIds.removeAll()
        lastTargets = nil
    }

    /// 이 블록의 표시를 맞춘다. `plan == nil`이면 표시 없음(있으면 끝냄).
    /// - Returns: 이 블록을 표시가 맡는지 (알림과는 상관없음)
    @discardableResult
    func sync(blockId: String, plan: Plan?) -> Bool {
        let availability = availability
        if availability == .unknown {
            return desired[blockId] != nil || activity(for: blockId) != nil
        }

        let now = Date.now
        let targets = availability == .available ? targetIds(now: now) : []
        noteTargets(targets)

        guard let plan, targets.contains(blockId), !failedBlockIds.contains(blockId) else {
            stop(blockId: blockId)
            return false
        }

        let state = Attributes.ContentState(
            title: plan.title,
            startDate: plan.start,
            endDate: max(plan.end, plan.start.addingTimeInterval(60)),
            isBundle: plan.isBundle,
            isStartConfirmed: TimeBlockStartConfirmStore.contains(blockId) ? true : nil
        )
        if desired[blockId] == state { return true }
        // 끝난 블록은 새로 띄우지 않고, 이미 떠 있는 것만 ✓로 남긴다
        if state.endDate <= now {
            guard activity(for: blockId) != nil else {
                desired.removeValue(forKey: blockId)
                return false
            }
            desired[blockId] = state
            return true
        }
        // 앱을 새로 켰을 때: 이미 같은 내용으로 떠 있거나 예약돼 있으면 그대로
        if desired[blockId] == nil, activity(for: blockId)?.content.state == state {
            desired[blockId] = state
            return true
        }
        desired[blockId] = state
        scheduleStartTimer(blockId: blockId, startDate: state.startDate)
        enqueue { [weak self] in
            await self?.apply(blockId: blockId, state: state)
        }
        return true
    }

    /// 줄에 쌓인 끝내기·바꾸기·예약이 다 끝날 때까지 (버튼처럼 앱이 뒤에서 잠깐 깨어 있을 때)
    func waitUntilIdle() async {
        await queue?.value
    }

    /// 블록이 지워졌을 때
    func end(blockIds: [String]) {
        blockIds.forEach { stop(blockId: $0) }
    }

    /// 잠금화면 표시를 탭해 앱에 들어왔을 때 — 끝난(✓) 표시를 내린다. 진행 중인 표시는 그대로.
    /// 자리가 비면 다음 블록을 예약해야 해서 내린 뒤 전체를 다시 맞춘다
    func dismissFinished() {
        let now = Date.now
        let finished = Activity<Attributes>.activities.filter {
            $0.content.state.endDate <= now && ($0.activityState == .active || $0.activityState == .stale)
        }
        guard !finished.isEmpty else { return }
        finished.forEach { stop(blockId: $0.attributes.blockId) }
        enqueue {
            await MainActor.run {
                TimeBlockService.shared.resyncAllUpcomingAlarms()
            }
        }
    }

    /// 계정 삭제 등
    func endAll() {
        desired.removeAll()
        enqueue {
            for activity in Activity<Attributes>.activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    /// 고른 블록이 아닌 표시(지운 블록·지난 날·먼 블록)를 먼저 끝낸다 — 자리가 비어야 새로 예약됨.
    /// 구독 확인 전이면 건드리지 않음
    func endActivitiesOutsideTargets() {
        let availability = availability
        guard availability != .unknown else { return }
        let targets = availability == .available ? targetIds(now: .now) : []
        let shown = Set(Activity<Attributes>.activities.map(\.attributes.blockId)).union(desired.keys)
        shown.subtracting(targets).forEach { stop(blockId: $0) }
    }

    // MARK: - Private

    private func targetIds(now: Date) -> Set<String> {
        TimeBlockService.shared.liveActivityTargetIds(
            now: now,
            window: Self.scheduleWindow,
            keepingEndedIds: Self.shownEndedIds(now: now),
            limit: Self.maxActivities
        )
    }

    private func noteTargets(_ targets: Set<String>) {
        defer { lastTargets = targets }
        guard let lastTargets, lastTargets != targets else { return }
        // 고른 블록이 바뀜 → 새로 든 블록은 표시를 예약해야 해서 전체를 다시 맞춘다
        Task { @MainActor in
            TimeBlockService.shared.resyncAllUpcomingAlarms()
        }
    }

    /// 지금 떠 있는 끝난(✓) 표시의 블록 — 다음 블록이 시작하기 전까지 고른 블록에 남긴다
    private static func shownEndedIds(now: Date) -> Set<String> {
        Set(Activity<Attributes>.activities.filter {
            $0.content.state.endDate <= now && ($0.activityState == .active || $0.activityState == .stale)
        }.map(\.attributes.blockId))
    }

    /// 블록이 시작되면 앞 블록의 끝난(✓) 표시를 내린다 (같은 블록이 그새 다른 시작 시각으로 바뀌었으면 건너뜀).
    /// 끝난 표시가 있을 때만 전체를 다시 맞춘다 — 그 블록은 다음 블록이 시작해 고른 블록에서 빠지므로 정리된다
    private func scheduleStartTimer(blockId: String, startDate: Date) {
        startTimers[blockId]?.cancel()
        guard startDate > .now else {
            startTimers[blockId] = nil
            return
        }
        startTimers[blockId] = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(startDate.timeIntervalSinceNow))
            guard !Task.isCancelled, let self, self.desired[blockId]?.startDate == startDate else { return }
            self.startTimers[blockId] = nil
            guard !Self.shownEndedIds(now: .now).isEmpty else { return }
            TimeBlockService.shared.resyncAllUpcomingAlarms()
        }
    }

    private func stop(blockId: String) {
        startTimers.removeValue(forKey: blockId)?.cancel()
        let hadDesired = desired.removeValue(forKey: blockId) != nil
        guard hadDesired || activity(for: blockId) != nil else { return }
        enqueue {
            for activity in Activity<Attributes>.activities where activity.attributes.blockId == blockId {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    /// 줄 차례가 왔을 때: 내용이 그새 또 바뀌었으면 건너뜀(뒤 요청이 처리), 진행 중인 표시는 내용만 바꿈, 아니면 끝내고 다시 예약
    private func apply(blockId: String, state: Attributes.ContentState) async {
        guard desired[blockId] == state else { return }
        let now = Date.now
        let existing = Activity<Attributes>.activities.filter {
            $0.attributes.blockId == blockId && $0.activityState != .ended && $0.activityState != .dismissed
        }
        // 이미 떠 있고 지금도 진행 중이면 내용만 바꾼다 (끝 시각·제목 변경, 「지금 시작」 등).
        // 시작이 미래로 밀렸으면 아래에서 내리고 새 시작 시각으로 다시 예약 — 실제 진행 중에만 보이게 (니나 2026-12-11).
        // 앱이 뒤에 있어 다시 예약이 안 되면, 앱을 열 때(전체 맞추기) 다시 예약된다
        if let started = existing.first(where: { $0.activityState != .pending }),
           existing.count == 1, state.startDate <= now {
            await started.update(ActivityContent(state: state, staleDate: state.endDate, relevanceScore: Self.relevanceScore(for: state)))
            return
        }
        for activity in existing {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
        guard state.endDate > now else { return }

        let attributes = Attributes(blockId: blockId)
        let content = ActivityContent(state: state, staleDate: state.endDate, relevanceScore: Self.relevanceScore(for: state))
        do {
            if state.startDate > now.addingTimeInterval(5) {
                // 시작 시각에 조용히 뜨게 (알림은 따로 보냄). 예약 시작은 소리 설정이 꼭 필요해서 0.5초 무음 파일을 쓴다
                let timeText = state.startDate.formatted(date: .omitted, time: .shortened)
                    + " – " + state.endDate.formatted(date: .omitted, time: .shortened)
                _ = try Activity.request(
                    attributes: attributes,
                    content: content,
                    pushType: nil,
                    style: .standard,
                    alertConfiguration: AlertConfiguration(
                        title: LocalizedStringResource(stringLiteral: state.title),
                        body: LocalizedStringResource(stringLiteral: timeText),
                        sound: .named(Self.silentSoundName)
                    ),
                    start: state.startDate
                )
            } else {
                // 진행 중인 블록: 앱이 앞에 있을 때만 바로 띄울 수 있음
                _ = try Activity.request(attributes: attributes, content: content, pushType: nil)
            }
            AppLogger.shared.log(.info, "LiveActivity", "블록 표시 예약 block=\(blockId) start=\(state.startDate)")
        } catch {
            AppLogger.shared.log(.warn, "LiveActivity", "블록 표시 예약 실패 block=\(blockId) error=\(error)")
            // 알림은 블록 설정대로 따로 가므로 표시만 포기 (다음 전체 맞추기 때 다시 시도)
            desired.removeValue(forKey: blockId)
            failedBlockIds.insert(blockId)
        }
    }

    /// 두 블록 표시가 같이 떠 있을 때 위(다이내믹 아일랜드·잠금화면 맨 위)에 올 순서.
    /// 시작이 늦은 블록일수록 큰 값 → 앱이 잠들어 앞 블록 표시를 못 내려도 다음 블록이 위로 온다 (니나 2026-12-13)
    private static func relevanceScore(for state: Attributes.ContentState) -> Double {
        state.startDate.timeIntervalSinceReferenceDate / 60
    }

    private func activity(for blockId: String) -> Activity<Attributes>? {
        Activity<Attributes>.activities.first {
            $0.attributes.blockId == blockId
                && $0.activityState != .ended
                && $0.activityState != .dismissed
        }
    }

    private func enqueue(_ operation: @escaping () async -> Void) {
        let previous = queue
        queue = Task {
            await previous?.value
            await operation()
        }
    }
}
