import Foundation
import SwiftData

/// 잠금화면 표시(Live Activity)를 맡길 블록 고르기.
/// 한 앱이 동시에 가질 수 있는 표시 수가 정해져 있고 예약한 것도 그 수에 들어가서(애플 문서),
/// 가장 가까운 블록 몇 개만 맡긴다 (나머지는 예전처럼 시작 알림)
extension TimeBlockService {
    /// 지금 보고 있는 플래너에서, 시작 알림을 켠 블록 중 시작이 가까운 순서로 `limit`개.
    /// 다른 플래너 블록은 예전처럼 시작 알림만 (다른 플래너 블록이 자리를 차지하지 않게).
    /// 끝난 지 `keepAfterEnd` 안인 체크 안 한 블록도 넣는다 (「끝날 시간이에요」로 남김) — 단 다음 블록이 이미 시작했으면 뺀다
    func liveActivityTargetIds(now: Date, window: TimeInterval, keepAfterEnd: TimeInterval, limit: Int) -> Set<String> {
        guard let plannerId = currentPlannerId else { return [] }
        let calendar = Calendar.current
        let todayStart = calendar.startOfDay(for: now)
        // 일과 시간이 새벽까지면 어제 블록이 아직 진행 중일 수 있어 어제부터
        let fromDay = calendar.date(byAdding: .day, value: -1, to: todayStart) ?? todayStart
        let toDay = calendar.date(byAdding: .day, value: 1, to: todayStart) ?? todayStart
        let descriptor = FetchDescriptor<TimeBlockItem>(
            predicate: #Predicate {
                $0.plannerId == plannerId && $0.day >= fromDay && $0.day <= toDay && $0.alarmEnabled && !$0.isCompleted
            }
        )
        let latestStart = now.addingTimeInterval(window)
        let candidates = ((try? context.fetch(descriptor)) ?? []).compactMap { item -> (id: String, start: Date, end: Date)? in
            let start = TimeBlockLayout.date(day: item.day, minute: item.startMinute)
            let end = TimeBlockLayout.date(day: item.day, minute: item.endMinute)
            guard end > now.addingTimeInterval(-keepAfterEnd), start <= latestStart else { return nil }
            return (item.id, start, end)
        }
        let started = candidates.filter { $0.start <= now }
        let kept = candidates.filter { candidate in
            guard candidate.end <= now else { return true }
            // 끝난 블록: 그 뒤에 시작한 블록이 있으면 자리를 넘긴다
            return !started.contains { $0.id != candidate.id && $0.start >= candidate.end }
        }
        return Set(kept.sorted { $0.start < $1.start }.prefix(limit).map(\.id))
    }

    /// 한 블록의 알림·표시만 다시 맞추기 (표시 예약이 실패해 시작 알림으로 바꿀 때)
    func resyncAlarm(blockId: String) {
        guard let item = fetchItem(id: blockId) else { return }
        syncAlarm(for: item)
    }
}
