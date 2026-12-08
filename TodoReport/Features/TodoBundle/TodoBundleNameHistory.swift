import Foundation

/// 묶음 이름 제안: 직접 쓴 이름 기록 + 기본 이름.
/// 기기에만 저장 (노션·iCloud에 안 올림), 플래너 구분 없이 같이 쓴다
enum TodoBundleNameHistory {
    private struct Entry: Codable {
        var name: String
        var count: Int
        var lastUsed: Date
    }

    private static let key = "todoBundleNameHistory.v1"
    private static let seededKey = "todoBundleNameHistorySeededV1"
    /// 기록은 최대 20개 (넘으면 오래 안 쓴 것부터 지움)
    private static let maxEntries = 20
    /// 알약은 최대 7개 (기본 이름 7개가 처음에 다 보이게)
    static let maxSuggestions = 7

    /// 기록이 없을 때 채우는 기본 이름 (많이 쓸 법한 순서). 앱 언어를 따른다
    private static var defaultNames: [String] {
        [
            String(localized: "아침 루틴"),
            String(localized: "외출"),
            String(localized: "책상에서"),
            String(localized: "컴퓨터 잡무"),
            String(localized: "자기 전"),
            String(localized: "연락하기"),
            String(localized: "점심시간"),
        ]
    }

    /// 보여 줄 이름: 쓴 이름(많이 쓴 순 → 최근 순) 먼저, 남는 자리는 기본 이름
    static func suggestions() -> [String] {
        seedIfNeeded()
        let used = load()
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.lastUsed > $1.lastUsed }
            .map(\.name)
        var result: [String] = []
        for name in used + defaultNames where !result.contains(name) {
            result.append(name)
            if result.count == maxSuggestions { break }
        }
        return result
    }

    /// 직접 쓴 이름을 저장할 때 (빈 이름·기본 이름은 부르는 쪽에서 거름)
    static func record(_ rawName: String, at date: Date = Date()) {
        let name = rawName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !name.isEmpty else { return }
        seedIfNeeded()
        var entries = load()
        if let index = entries.firstIndex(where: { $0.name == name }) {
            entries[index].count += 1
            entries[index].lastUsed = date
        } else {
            entries.append(Entry(name: name, count: 1, lastUsed: date))
        }
        save(entries)
    }

    /// 처음 한 번: 지금 남아 있는 묶음 이름으로 채움 (업데이트하자마자 쓰던 이름이 보이게)
    private static func seedIfNeeded() {
        guard !UserDefaults.standard.bool(forKey: seededKey) else { return }
        UserDefaults.standard.set(true, forKey: seededKey)
        var entries = load()
        for item in TodoBundleStore.shared.fetchAll() {
            guard let name = item.customTitle?.trimmingCharacters(in: .whitespacesAndNewlines),
                  !name.isEmpty else { continue }
            if let index = entries.firstIndex(where: { $0.name == name }) {
                entries[index].count += 1
                entries[index].lastUsed = max(entries[index].lastUsed, item.createdAt)
            } else {
                entries.append(Entry(name: name, count: 1, lastUsed: item.createdAt))
            }
        }
        save(entries)
    }

    private static func load() -> [Entry] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let entries = try? JSONDecoder().decode([Entry].self, from: data) else { return [] }
        return entries
    }

    private static func save(_ entries: [Entry]) {
        let kept = entries.sorted { $0.lastUsed > $1.lastUsed }.prefix(maxEntries)
        guard let data = try? JSONEncoder().encode(Array(kept)) else { return }
        UserDefaults.standard.set(data, forKey: key)
    }
}
