import Foundation

/// 투두 탭에서 접은 묶음 id를 기기에 기억한다 (앱을 새로 켜도 접은 그대로).
/// 화면 표시 전용이라 노션·iCloud에는 안 올린다
enum TodoBundleCollapseStore {
    private static let key = "todoBundleCollapsedIds"

    /// 저장된 접은 묶음. 이미 지운 묶음 id는 여기서 빼고 다시 저장한다 (목록이 계속 쌓이지 않게)
    static func load() -> Set<String> {
        let saved = UserDefaults.standard.stringArray(forKey: key) ?? []
        guard !saved.isEmpty else { return [] }
        let existing = TodoBundleStore.shared.fetch(ids: saved)
        let kept = Set(saved.filter { existing[$0] != nil })
        if kept.count != saved.count {
            save(kept)
        }
        return kept
    }

    static func save(_ ids: Set<String>) {
        if ids.isEmpty {
            UserDefaults.standard.removeObject(forKey: key)
        } else {
            UserDefaults.standard.set(ids.sorted(), forKey: key)
        }
    }
}
