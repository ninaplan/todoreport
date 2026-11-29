import Foundation
import Observation

/// 리포트 탭 카드 이름표. 저장할 때 rawValue를 쓰므로 이름을 바꾸지 말 것 (바꾸면 저장된 순서가 끊김)
enum ReportCardID: String, CaseIterable {
    case pledge
    case moodCalendar
    case monthlyDone
    case monthlyRoutine
    case monthlyPattern
    case summary
    case completion
    case categoryStats
    case weeklyRoutine
    case timeUsage
    case rating
    case reviewTimeline
    case notionSave

    /// 편집 시트에 보이는 카드 이름
    var title: String {
        switch self {
        case .pledge: return String(localized: "이번 달 다짐")
        case .moodCalendar: return String(localized: "한 달 한눈에 보기")
        case .monthlyDone: return String(localized: "이달에 해낸 것")
        case .monthlyRoutine: return String(localized: "나의 루틴")
        case .monthlyPattern: return String(localized: "나의 패턴")
        case .summary: return String(localized: "요약")
        case .completion: return String(localized: "완료율")
        case .categoryStats: return String(localized: "카테고리별 완료율")
        case .weeklyRoutine: return String(localized: "이번 주 루틴")
        case .timeUsage: return String(localized: "집중한 시간")
        case .rating: return RatingLabel.title(RatingLabel.current)
        case .reviewTimeline: return String(localized: "하루 리뷰")
        case .notionSave: return String(localized: "노션에 저장")
        }
    }
}

/// 기간마다 「맨 위 고정 · 움직이는 카드(기본 순서) · 맨 아래 고정」
struct ReportCardLayout {
    let fixedTop: [ReportCardID]
    let movableDefault: [ReportCardID]
    let fixedBottom: [ReportCardID]

    static func layout(for period: ReportPeriod) -> ReportCardLayout {
        switch period {
        case .weekly:
            return ReportCardLayout(
                fixedTop: [.summary],
                movableDefault: [.completion, .categoryStats, .weeklyRoutine, .timeUsage, .rating, .reviewTimeline],
                fixedBottom: [.notionSave]
            )
        case .monthly:
            // 임시: 맨 아래는 「○월 리포트」 카드를 만들 때 바꾸고, 요약·별점·하루 리뷰는 새 카드가 다 들어오면 뺀다
            return ReportCardLayout(
                fixedTop: [.pledge],
                movableDefault: [.moodCalendar, .monthlyDone, .monthlyRoutine, .monthlyPattern, .summary, .completion, .categoryStats, .timeUsage, .rating, .reviewTimeline],
                fixedBottom: [.notionSave]
            )
        }
    }
}

/// 리포트 카드 순서·숨김 (앱 전체 하나, 주간·월간 따로, 기기에만 저장)
@Observable
final class ReportCardLayoutStore {
    static let shared = ReportCardLayoutStore()

    private var orders: [ReportPeriod: [ReportCardID]] = [:]
    private var hidden: [ReportPeriod: Set<ReportCardID>] = [:]

    private init() {
        for period in ReportPeriod.allCases {
            let defaults = UserDefaults.standard
            let savedOrder = (defaults.stringArray(forKey: Self.orderKey(period)) ?? []).compactMap(ReportCardID.init(rawValue:))
            orders[period] = Self.merged(saved: savedOrder, defaultOrder: ReportCardLayout.layout(for: period).movableDefault)
            let savedHidden = (defaults.stringArray(forKey: Self.hiddenKey(period)) ?? []).compactMap(ReportCardID.init(rawValue:))
            hidden[period] = Set(savedHidden)
        }
    }

    // MARK: - 읽기

    /// 움직이는 카드 순서 (숨긴 카드 포함)
    func movableOrder(for period: ReportPeriod) -> [ReportCardID] {
        orders[period] ?? ReportCardLayout.layout(for: period).movableDefault
    }

    func isHidden(_ id: ReportCardID, in period: ReportPeriod) -> Bool {
        hidden[period]?.contains(id) ?? false
    }

    /// 화면에 그릴 카드 (고정 + 켜진 카드, 순서대로)
    func visibleCards(for period: ReportPeriod) -> [ReportCardID] {
        let layout = ReportCardLayout.layout(for: period)
        let middle = movableOrder(for: period).filter { !isHidden($0, in: period) }
        return layout.fixedTop + middle + layout.fixedBottom
    }

    /// 기본 순서·전부 켜짐 상태인지 (「기본 순서로 되돌리기」 버튼 흐리게)
    func isDefault(for period: ReportPeriod) -> Bool {
        movableOrder(for: period) == ReportCardLayout.layout(for: period).movableDefault
            && (hidden[period] ?? []).isEmpty
    }

    // MARK: - 바꾸기

    func setOrder(_ newOrder: [ReportCardID], for period: ReportPeriod) {
        let merged = Self.merged(saved: newOrder, defaultOrder: ReportCardLayout.layout(for: period).movableDefault)
        guard merged != orders[period] else { return }
        orders[period] = merged
        UserDefaults.standard.set(merged.map(\.rawValue), forKey: Self.orderKey(period))
    }

    func setHidden(_ isHidden: Bool, _ id: ReportCardID, in period: ReportPeriod) {
        var set = hidden[period] ?? []
        if isHidden { set.insert(id) } else { set.remove(id) }
        hidden[period] = set
        UserDefaults.standard.set(set.map(\.rawValue).sorted(), forKey: Self.hiddenKey(period))
    }

    func resetToDefault(for period: ReportPeriod) {
        orders[period] = ReportCardLayout.layout(for: period).movableDefault
        hidden[period] = []
        UserDefaults.standard.removeObject(forKey: Self.orderKey(period))
        UserDefaults.standard.removeObject(forKey: Self.hiddenKey(period))
    }

    // MARK: - 내부

    private static func orderKey(_ period: ReportPeriod) -> String {
        "reportCardOrder.\(period == .weekly ? "weekly" : "monthly")"
    }

    private static func hiddenKey(_ period: ReportPeriod) -> String {
        "reportCardHidden.\(period == .weekly ? "weekly" : "monthly")"
    }

    /// 저장된 순서에서 지금 없는 카드는 빼고, 새로 생긴 카드는 기본 순서상 바로 앞 카드 뒤에 끼워 넣는다
    /// (업데이트로 카드가 늘거나 줄어도 사용자가 정한 순서가 깨지지 않게)
    private static func merged(saved: [ReportCardID], defaultOrder: [ReportCardID]) -> [ReportCardID] {
        var result: [ReportCardID] = []
        for id in saved where defaultOrder.contains(id) && !result.contains(id) {
            result.append(id)
        }
        for (index, id) in defaultOrder.enumerated() where !result.contains(id) {
            let previous = defaultOrder[..<index].last { result.contains($0) }
            if let previous, let position = result.firstIndex(of: previous) {
                result.insert(id, at: position + 1)
            } else {
                result.insert(id, at: 0)
            }
        }
        return result
    }
}
