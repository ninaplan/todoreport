import SwiftData
import Foundation

/// 달이 끝날 때 저장하는 그달 분석 결과(월별 요약). 「나의 패턴」이 지난 달들과 비교할 때 쓴다.
/// 할 일 수천 개를 매번 다시 계산하지 않고, 오래된 할 일이 기기에 없어도 결과가 남게 하려는 것.
/// 내용(`payload`)은 JSON — 형식은 `version`으로 구분해 나중에 바꿀 수 있게 함. 로컬 전용.
@Model
final class MonthlyInsightSnapshot {
    /// `MonthlyInsightSnapshot.makeId(plannerId:year:month:)` — 같은 플래너·달은 하나만
    @Attribute(.unique) var id: String
    var plannerId: String?
    var year: Int
    var month: Int
    var version: Int
    var payload: Data
    var createdAt: Date

    init(plannerId: String?, year: Int, month: Int, version: Int, payload: Data) {
        self.id = Self.makeId(plannerId: plannerId, year: year, month: month)
        self.plannerId = plannerId
        self.year = year
        self.month = month
        self.version = version
        self.payload = payload
        self.createdAt = .now
    }

    static func makeId(plannerId: String?, year: Int, month: Int) -> String {
        "\(plannerId ?? "none")-\(year)-\(month)"
    }
}
