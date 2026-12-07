import SwiftUI

/// 「미완료 모아보기」 줄 동작. 스와이프·길게 누르기 메뉴가 같이 쓴다
enum OverdueRowAction: String, Identifiable, CaseIterable {
    case edit
    case moveToToday
    case changeDate
    case sendToInbox
    case delete

    var id: String { rawValue }

    static let leadingSwipe: [OverdueRowAction] = [.moveToToday]
    static let trailingSwipe: [OverdueRowAction] = [.delete, .changeDate]
    static let contextMenu: [OverdueRowAction] = [.edit, .moveToToday, .changeDate, .sendToInbox, .delete]

    var title: String {
        switch self {
        case .edit: return String(localized: "편집")
        case .moveToToday: return String(localized: "오늘하기")
        case .changeDate: return String(localized: "날짜 변경")
        case .sendToInbox: return String(localized: "수집함으로 보내기")
        case .delete: return String(localized: "삭제")
        }
    }

    var systemImage: String {
        switch self {
        case .edit: return "pencil"
        case .moveToToday: return "sun.max"
        case .changeDate: return "calendar"
        case .sendToInbox: return "tray"
        case .delete: return "trash"
        }
    }

    var tint: Color {
        switch self {
        case .edit: return .primary
        case .moveToToday: return .blue
        case .changeDate: return Color(red: 1, green: 0.584, blue: 0)
        case .sendToInbox: return .blue
        case .delete: return .red
        }
    }

    var isDestructive: Bool { self == .delete }
}
