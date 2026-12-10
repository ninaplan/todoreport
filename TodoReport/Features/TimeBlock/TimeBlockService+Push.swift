import Foundation
import SwiftData

/// 블록 시각을 바꾸면서 겹치는 뒤 블록만 밀기 (늦게 끝내기, 나중에 「10분 뒤에」)
struct TimeBlockTimeChange {
    let id: String
    let startMinute: Int
    let endMinute: Int

    init(item: TimeBlockItem) {
        id = item.id
        startMinute = item.startMinute
        endMinute = item.endMinute
    }
}

extension TimeBlockService {
    /// 밀 때 시작 시각을 이 단위로 올린다 (10:07에 끝나면 뒤 블록은 10:10 시작, 니나 결정)
    static let pushStepMinutes = 5

    /// 이 블록을 새 시각으로 옮기고, 그 때문에 겹치는 뒤 블록을 차례로 민다 (밀린 블록이 또 겹치면 그 뒤도).
    /// 겹치지 않는 블록은 그대로. 밀다가 다음 날 새벽 한계를 넘으면 아무것도 바꾸지 않고 오류
    /// - Returns: 바뀐 블록들의 이전 시각 (이 블록 먼저, 밀린 블록은 시작 순서대로)
    func moveBlockPushingLater(blockId: String, startMinute: Int, endMinute: Int) throws -> [TimeBlockTimeChange] {
        guard let item = fetchItem(id: blockId) else { return [] }
        guard startMinute >= 0, endMinute > startMinute,
              endMinute <= TimeBlockDayRange.latestEndMinute else {
            throw TimeBlockError.invalidRange
        }
        let visibleIds = Set(
            fetchBlocks(day: item.day)
                .filter { $0.id != blockId && isTodoOnBlockDay($0) }
                .map(\.id)
        )
        let day = item.day
        let descriptor = FetchDescriptor<TimeBlockItem>(
            predicate: #Predicate { $0.day == day },
            sortBy: [SortDescriptor(\.startMinute)]
        )
        // 원래 이 블록 뒤에 있던 블록만 (앞 블록은 건드리지 않음)
        let later = ((try? context.fetch(descriptor)) ?? [])
            .filter { visibleIds.contains($0.id) && $0.startMinute >= item.startMinute }

        // 먼저 계산만 하고, 다 들어가면 한 번에 바꾼다
        var plan: [(item: TimeBlockItem, start: Int, end: Int)] = []
        var cursor = endMinute
        for block in later {
            guard block.startMinute < cursor else { break }
            let newStart = Self.roundUpToPushStep(cursor)
            let newEnd = block.endMinute + (newStart - block.startMinute)
            guard newEnd <= TimeBlockDayRange.latestEndMinute else { throw TimeBlockError.invalidRange }
            plan.append((block, newStart, newEnd))
            cursor = newEnd
        }

        var changes = [TimeBlockTimeChange(item: item)]
        item.startMinute = startMinute
        item.endMinute = endMinute
        for step in plan {
            changes.append(TimeBlockTimeChange(item: step.item))
            step.item.startMinute = step.start
            step.item.endMinute = step.end
        }
        try saveContext()
        syncAlarm(for: item)
        plan.forEach { syncAlarm(for: $0.item) }
        return changes
    }

    /// 되돌리기: 바뀐 블록들을 이전 시각으로 (겹침 검사 없이 — 바로 전 상태라 겹치지 않음)
    func restoreBlockTimes(_ changes: [TimeBlockTimeChange]) throws {
        let items = changes.compactMap { change in fetchItem(id: change.id).map { (change, $0) } }
        for (change, item) in items {
            item.startMinute = change.startMinute
            item.endMinute = change.endMinute
        }
        try saveContext()
        items.forEach { syncAlarm(for: $0.1) }
    }

    private static func roundUpToPushStep(_ minute: Int) -> Int {
        let step = pushStepMinutes
        return ((minute + step - 1) / step) * step
    }
}
