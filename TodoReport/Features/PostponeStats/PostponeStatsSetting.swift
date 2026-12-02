import Foundation
import Observation

/// 「미룬 일도 완료율에 넣기」 플래너별 스위치. 기본 꺼짐.
/// 투두 탭 ⋯ 메뉴와 설정 → 플래너가 같은 값을 쓴다. 기기에만 저장 (재설치하면 꺼짐).
@Observable
final class PostponeStatsSetting {
    static let shared = PostponeStatsSetting()
    static let storageKey = "postponeStatsIncludedPlannerIds"

    /// 켠 플래너 id
    private(set) var enabledPlannerIds: Set<String>

    private init() {
        let stored = UserDefaults.standard.stringArray(forKey: Self.storageKey) ?? []
        enabledPlannerIds = Set(stored)
    }

    func isEnabled(plannerId: String?) -> Bool {
        guard let plannerId, !plannerId.isEmpty else { return false }
        return enabledPlannerIds.contains(plannerId)
    }

    func setEnabled(_ enabled: Bool, plannerId: String) {
        guard !plannerId.isEmpty else { return }
        if enabled {
            enabledPlannerIds.insert(plannerId)
        } else {
            enabledPlannerIds.remove(plannerId)
        }
        save()
    }

    /// 플래너를 지울 때
    func remove(plannerId: String) {
        guard enabledPlannerIds.remove(plannerId) != nil else { return }
        save()
    }

    private func save() {
        if enabledPlannerIds.isEmpty {
            UserDefaults.standard.removeObject(forKey: Self.storageKey)
        } else {
            UserDefaults.standard.set(enabledPlannerIds.sorted(), forKey: Self.storageKey)
        }
    }
}
