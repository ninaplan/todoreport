import Foundation

extension Notification.Name {
    /// 할 일이 바뀌었다 (수정·날짜 변경·완료·삭제·되살리기). userInfo `todoIds: [String]`
    static let todosDidChange = Notification.Name("todosDidChange")
}

/// 할 일이 바뀐 걸 다른 기능(타임블록 알림 등)에 알리는 신호.
/// 할 일 코드가 다른 기능을 직접 부르지 않게 신호만 보낸다 (제1원칙)
enum TodoChangeNotice {
    static let todoIdsKey = "todoIds"

    static func post(todoIds: [String]) {
        guard !todoIds.isEmpty else { return }
        NotificationCenter.default.post(name: .todosDidChange, object: nil, userInfo: [todoIdsKey: todoIds])
    }
}
