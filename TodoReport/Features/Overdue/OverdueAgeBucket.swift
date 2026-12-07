import Foundation

/// 「미완료 모아보기」 기간 칸. 최근 7일은 헤더 없이 펼침, 나머지는 접힌 채 시작
enum OverdueAgeBucket: String, CaseIterable, Identifiable {
    case recent
    case weekPlus
    case monthPlus

    var id: String { rawValue }

    static let collapsibleCases: [OverdueAgeBucket] = [.weekPlus, .monthPlus]

    var headerTitle: String {
        switch self {
        case .recent: return ""
        case .weekPlus: return String(localized: "7일 이전")
        case .monthPlus: return String(localized: "30일 이전")
        }
    }

    /// 할 일 날짜가 오늘보다 며칠 전인지로 나눈다 (1~7일 / 8~30일 / 31일~)
    static func bucket(for date: Date, today: Date) -> OverdueAgeBucket {
        let calendar = Calendar.current
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: date),
            to: calendar.startOfDay(for: today)
        ).day ?? 0
        if days <= 7 { return .recent }
        if days <= 30 { return .weekPlus }
        return .monthPlus
    }
}
