import Foundation
import SwiftData

/// 월간 리포트 「이번 달 다짐」 읽기·쓰기. 플래너·달마다 1개, 기기에만 저장 (노션 반영은 노션 저장 정리 때)
final class MonthlyPledgeService {
    static let shared = MonthlyPledgeService()
    /// 한 줄 다짐 최대 글자 수
    static let maxLength = 40

    private init() {}

    private var context: ModelContext { PersistenceController.shared.context }

    func pledgeText(plannerId: String?, year: Int, month: Int) -> String? {
        fetch(plannerId: plannerId, year: year, month: month)?.text
    }

    /// 앞뒤 공백을 지우고 최대 글자 수로 잘라 저장. 비어 있으면 그 달 다짐을 지운다
    func save(_ rawText: String, plannerId: String?, year: Int, month: Int) {
        let text = String(rawText.trimmingCharacters(in: .whitespacesAndNewlines).prefix(Self.maxLength))
        let existing = fetch(plannerId: plannerId, year: year, month: month)

        if text.isEmpty {
            guard let existing else { return }
            context.delete(existing)
        } else if let existing {
            guard existing.text != text else { return }
            existing.text = text
            existing.updatedAt = .now
        } else {
            context.insert(MonthlyPledgeItem(plannerId: plannerId, year: year, month: month, text: text))
        }

        do {
            try context.save()
        } catch {
            AppLogger.shared.error("MonthlyPledge", "다짐 저장 실패 \(error.localizedDescription)")
        }
    }

    private func fetch(plannerId: String?, year: Int, month: Int) -> MonthlyPledgeItem? {
        let id = MonthlyPledgeItem.makeId(plannerId: plannerId, year: year, month: month)
        var descriptor = FetchDescriptor<MonthlyPledgeItem>(predicate: #Predicate { $0.id == id })
        descriptor.fetchLimit = 1
        return try? context.fetch(descriptor).first
    }
}
