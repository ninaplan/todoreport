import SwiftData
import Foundation

/// 월간 리포트 맨 위 「이번 달 다짐」. 플래너·달마다 1개.
/// 지금은 기기에만 저장 — 노션 월간 리포트 반영은 노션 저장 정리 때(백엔드).
@Model
final class MonthlyPledgeItem {
    /// `MonthlyPledgeItem.makeId(plannerId:year:month:)` — 같은 플래너·달은 하나만
    @Attribute(.unique) var id: String
    var plannerId: String?
    var year: Int
    var month: Int
    var text: String
    var createdAt: Date
    var updatedAt: Date

    init(plannerId: String?, year: Int, month: Int, text: String) {
        self.id = Self.makeId(plannerId: plannerId, year: year, month: month)
        self.plannerId = plannerId
        self.year = year
        self.month = month
        self.text = text
        self.createdAt = .now
        self.updatedAt = .now
    }

    static func makeId(plannerId: String?, year: Int, month: Int) -> String {
        "\(plannerId ?? "none")-\(year)-\(month)"
    }
}
