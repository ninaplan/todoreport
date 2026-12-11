import Foundation

/// 잠금화면 [시작]을 누른 블록 (누르면 [시작] 버튼을 숨기려고). 기기 전용, 블록 데이터 칸은 늘리지 않음.
/// 이틀 지난 기록은 넣을 때 정리
enum TimeBlockStartConfirmStore {
    private static let key = "timeBlockStartConfirmedIds"
    private static let keepDuration: TimeInterval = 2 * 24 * 60 * 60

    static func contains(_ blockId: String) -> Bool {
        load()[blockId] != nil
    }

    static func insert(_ blockId: String) {
        let now = Date.now
        var entries = load().filter { now.timeIntervalSince1970 - $0.value < keepDuration }
        entries[blockId] = now.timeIntervalSince1970
        UserDefaults.standard.set(entries, forKey: key)
    }

    private static func load() -> [String: Double] {
        UserDefaults.standard.dictionary(forKey: key) as? [String: Double] ?? [:]
    }
}
