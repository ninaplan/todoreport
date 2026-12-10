import Foundation
import UserNotifications

/// 블록 시작 알림. 할 일 알림(`TodoNotificationManager`, identifier = todo.id)과 따로 관리한다.
final class TimeBlockNotificationManager {
    static let shared = TimeBlockNotificationManager()
    private init() {}

    /// 알림을 탭했을 때 블록 알림인지 가리는 데도 씀 (`AppNotificationDelegate`)
    static let identifierPrefix = "timeblock-"

    /// ⋯ 메뉴 「새 블록 기본 알림 › 시작 알림」 (기본 켜짐). 새로 만드는 블록의 기본값일 뿐, 이미 있는 블록은 블록 설정을 따른다
    var isGloballyEnabled: Bool {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: TimeBlockLayout.startAlarmEnabledKey) != nil else { return true }
        return defaults.bool(forKey: TimeBlockLayout.startAlarmEnabledKey)
    }

    /// ⋯ 메뉴 「새 블록 기본 알림 › 종료 알림」 (기본 꺼짐). 새 블록의 기본값
    var isEndGloballyEnabled: Bool {
        UserDefaults.standard.bool(forKey: TimeBlockLayout.endAlarmEnabledKey)
    }

    func setGloballyEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: TimeBlockLayout.startAlarmEnabledKey)
    }

    func setEndGloballyEnabled(_ enabled: Bool) {
        UserDefaults.standard.set(enabled, forKey: TimeBlockLayout.endAlarmEnabledKey)
    }

    /// 조건이 맞으면 등록, 아니면 취소. 블록·할 일이 바뀔 때마다 호출한다. (시작·종료 알림 각각)
    func sync(block: TimeBlock, todo: Todo?) {
        let startId = Self.identifier(for: block.id)
        let endId = Self.endIdentifier(for: block.id)
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [startId, endId])

        let liveActivity = TimeBlockLiveActivityManager.shared
        // 할 일 전체 완료 또는 이 블록만 완료면 알림 없음 (같은 할 일의 다른 블록 알림은 그대로)
        // 할 일이 다른 날·수집함으로 옮겨졌으면 블록은 숨겨지므로 알림도 없음 (돌아오면 다시 맞춤)
        guard let todo, !todo.isCompleted, !block.isCompleted,
              let todoDate = todo.date, Calendar.current.isDate(todoDate, inSameDayAs: block.day) else {
            liveActivity.sync(blockId: block.id, plan: nil)
            return
        }
        let startDate = TimeBlockLayout.date(day: block.day, minute: block.startMinute)
        let endDate = TimeBlockLayout.date(day: block.day, minute: block.endMinute)
        let startText = startDate.formatted(date: .omitted, time: .shortened)
        let endText = endDate.formatted(date: .omitted, time: .shortened)
        let startBody = String(localized: "\(startText) – \(endText) 블록을 시작할 시간이에요.")

        // 시작 알림을 켠 블록은 잠금화면 표시로도 알려 준다 → 표시가 있으면 시작 알림은 생략 (두 번 울리지 않게)
        let isShownOnLockScreen = liveActivity.sync(
            blockId: block.id,
            plan: block.alarmEnabled
                ? .init(blockId: block.id, title: todo.title, start: startDate, end: endDate, isBundle: false, alertBody: startBody)
                : nil
        )

        // 울릴지는 블록 설정만 본다 (메뉴는 새 블록 기본값이라 여기서 막지 않음)
        if block.alarmEnabled, startDate > .now, !isShownOnLockScreen,
           !isDuplicateOfTodoAlarm(todo: todo, fireDate: startDate) {
            add(
                identifier: startId,
                title: todo.title,
                body: startBody,
                fireDate: startDate
            )
        }
        if block.endAlarmEnabled, endDate > .now {
            add(
                identifier: endId,
                title: todo.title,
                body: String(localized: "\(startText) – \(endText) 블록이 끝날 시간이에요."),
                fireDate: endDate
            )
        }
    }

    /// 묶음 블록 알림. 제목은 묶음 이름, 묶은 할 일을 모두 끝냈으면(`isDone`) 없음
    func syncBundle(block: TimeBlock, title: String, isDone: Bool) {
        let startId = Self.identifier(for: block.id)
        let endId = Self.endIdentifier(for: block.id)
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [startId, endId])
        let liveActivity = TimeBlockLiveActivityManager.shared
        guard !isDone, !block.isCompleted else {
            liveActivity.sync(blockId: block.id, plan: nil)
            return
        }
        let startDate = TimeBlockLayout.date(day: block.day, minute: block.startMinute)
        let endDate = TimeBlockLayout.date(day: block.day, minute: block.endMinute)
        let startText = startDate.formatted(date: .omitted, time: .shortened)
        let endText = endDate.formatted(date: .omitted, time: .shortened)
        let startBody = String(localized: "\(startText) – \(endText) 블록을 시작할 시간이에요.")
        let isShownOnLockScreen = liveActivity.sync(
            blockId: block.id,
            plan: block.alarmEnabled
                ? .init(blockId: block.id, title: title, start: startDate, end: endDate, isBundle: true, alertBody: startBody)
                : nil
        )
        if block.alarmEnabled, startDate > .now, !isShownOnLockScreen {
            add(
                identifier: startId,
                title: title,
                body: startBody,
                fireDate: startDate
            )
        }
        if block.endAlarmEnabled, endDate > .now {
            add(
                identifier: endId,
                title: title,
                body: String(localized: "\(startText) – \(endText) 블록이 끝날 시간이에요."),
                fireDate: endDate
            )
        }
    }

    /// 블록 알림(시작·종료)만 전부 취소. 계정 삭제용 — 할 일·리포트 알림은 건드리지 않는다 (잠금화면 표시도 끝냄)
    func cancelAll() {
        TimeBlockLiveActivityManager.shared.endAll()
        let prefix = Self.identifierPrefix
        Task {
            let center = UNUserNotificationCenter.current()
            let ids = await center.pendingNotificationRequests()
                .map(\.identifier)
                .filter { $0.hasPrefix(prefix) }
            center.removePendingNotificationRequests(withIdentifiers: ids)
        }
    }

    func cancel(blockIds: [String]) {
        guard !blockIds.isEmpty else { return }
        TimeBlockLiveActivityManager.shared.end(blockIds: blockIds)
        let ids = blockIds.flatMap { [Self.identifier(for: $0), Self.endIdentifier(for: $0)] }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: ids)
    }

    /// 할 일 자체 알림이 같은 시각에 울리면 블록 시작 알림은 생략 (두 번 울리지 않게)
    private func isDuplicateOfTodoAlarm(todo: Todo, fireDate: Date) -> Bool {
        guard let scheduled = todo.scheduledTime, todo.alarmOffset == 0 else { return false }
        return abs(scheduled.timeIntervalSince(fireDate)) < 60
    }

    private func add(identifier: String, title: String, body: String, fireDate: Date) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        UNUserNotificationCenter.current()
            .add(UNNotificationRequest(identifier: identifier, content: content, trigger: trigger))
    }

    private static func endIdentifier(for blockId: String) -> String {
        identifierPrefix + "end-" + blockId
    }

    private static func identifier(for blockId: String) -> String {
        identifierPrefix + blockId
    }
}
