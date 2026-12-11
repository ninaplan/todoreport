import Foundation

/// 실시간 현황 버튼 동작 (앱 쪽). 블록 시각·완료는 평소 경로(`TimeBlockService`)로 바꾸고,
/// 알림·실시간 현황은 그 경로가 다시 맞춘다. 앱이 꺼져 있으면 iOS가 앱을 뒤에서 잠깐 깨워 실행한다
@MainActor
final class TimeBlockLiveActivityActionHandler: TimeBlockActivityActionHandling {
    static let shared = TimeBlockLiveActivityActionHandler()
    private init() {}

    /// [시작]: 블록 시작을 지금(분 단위)으로. 끝은 그대로 (니나 결정 A — 실제 끝은 [끝]으로 기록)
    func startBlock(blockId: String) async {
        let service = TimeBlockService.shared
        guard let item = service.fetchItem(id: blockId), !item.isCompleted else { return }
        let nowMinute = TimeBlockLayout.minutesSince(day: item.day, until: .now)
        TimeBlockStartConfirmStore.insert(blockId)
        do {
            // 끝 1분 전까지만 시작을 옮긴다 (이미 끝 시각이면 시각은 그대로, 버튼만 숨김)
            if nowMinute > item.startMinute, nowMinute < item.endMinute {
                try service.updateBlockTime(id: blockId, startMinute: nowMinute, endMinute: item.endMinute)
            } else {
                service.syncAlarm(for: item)
            }
            AppLogger.shared.log(.info, "LiveActivity", "블록 시작 기록 block=\(blockId) start=\(nowMinute)")
        } catch {
            AppLogger.shared.log(.warn, "LiveActivity", "블록 시작 기록 실패 block=\(blockId) error=\(error)")
        }
        // 열려 있던 투두·타임블록 화면이 바뀐 블록을 다시 읽게
        MainTabCoordinator.shared.notifyLocalDataChangedOutside()
        await TimeBlockLiveActivityManager.shared.waitUntilIdle()
    }

    /// [끝]: 앱의 「지금으로 바꾸기」와 같음 — 끝을 지금으로 줄이거나 늘리고 완료, 늘었으면 겹치는 뒤 블록을 5분 단위로 밂
    func finishBlock(blockId: String) async {
        let service = TimeBlockService.shared
        guard let item = service.fetchItem(id: blockId), !item.isCompleted else { return }
        do {
            try await service.finishBlockEarly(blockId: blockId, now: .now)
            AppLogger.shared.log(.info, "LiveActivity", "블록 끝 기록 block=\(blockId)")
        } catch {
            AppLogger.shared.log(.warn, "LiveActivity", "블록 끝 기록 실패 block=\(blockId) error=\(error)")
        }
        MainTabCoordinator.shared.notifyLocalDataChangedOutside()
        await TimeBlockLiveActivityManager.shared.waitUntilIdle()
    }
}
