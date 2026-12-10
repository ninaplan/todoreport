import UserNotifications

final class AppNotificationDelegate: NSObject, UNUserNotificationCenterDelegate {
    static let shared = AppNotificationDelegate()

    private override init() {
        super.init()
    }

    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        let id = notification.request.identifier
        if id.hasPrefix("report-save-reminder") {
            completionHandler([.banner, .sound, .list])
        } else {
            completionHandler([.banner, .sound, .list])
        }
    }

    /// 알림을 탭했을 때. 블록 알림(시작·종료)이면 타임블록 탭으로, 나머지는 예전처럼 앱만 연다
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        let id = response.notification.request.identifier
        if id.hasPrefix(TimeBlockNotificationManager.identifierPrefix) {
            Task { @MainActor in
                MainTabCoordinator.shared.openTimeBlockFromOutside()
            }
        }
        completionHandler()
    }
}
