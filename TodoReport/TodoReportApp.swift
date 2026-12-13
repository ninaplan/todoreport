import SwiftUI
import SwiftData
import UserNotifications

@main
struct TodoReportApp: App {
    @AppStorage("onboardingCompleted") private var onboardingCompleted = false
    @AppStorage("appColorScheme") private var appColorScheme: String = "system"
    @AppStorage("lastSeenWhatsNewVersion") private var lastSeenWhatsNewVersion = ""
    @Environment(\.scenePhase) private var scenePhase
    @State private var showPlannerDowngrade: Bool = false
    @State private var showPaywall: Bool = false
    @State private var showWhatsNewPopup: Bool = false

    init() {
        // 실시간 현황 버튼(지금은 화면에서 뺌, 코드만 남김)은 앱이 꺼져 있어도 앱을 뒤에서 깨워 실행 → 화면보다 먼저 등록
        TimeBlockActivityActions.handler = TimeBlockLiveActivityActionHandler.shared
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if let error = PersistenceController.shared.initializationError {
                    PersistenceErrorView(error: error)
                } else if onboardingCompleted {
                    MainTabView(onAccountDeleted: { onboardingCompleted = false })
                        .onAppear { presentWhatsNewPopupIfNeeded() }
                        .sheet(isPresented: $showWhatsNewPopup, onDismiss: markLatestWhatsNewAsSeen) {
                            if let release = whatsNewReleases.first {
                                WhatsNewPopupView(release: release) {
                                    showWhatsNewPopup = false
                                }
                            }
                        }
                        .onChange(of: showWhatsNewPopup) { _, presented in
                            MainTabCoordinator.shared.isWhatsNewPopupPresented = presented
                        }
                } else {
                    OnboardingView {
                        markLatestWhatsNewAsSeen()
                        // 신규 설치자 — 인라인 수정 말풍선 생략
                        UserDefaults.standard.set(true, forKey: "hasSeenInlineEditHint")
                        onboardingCompleted = true
                    }
                }
            }
            .onAppear {
                NetworkMonitor.shared.start()
                // 노션 열쇠 거절(401) 감지 → 열쇠 새로 받기·「다시 연결」 안내
                NotionConnectionHealth.shared.start()
                TabBarAppearance.applyNockAccent()
                // 앱 실행 시 로그 파일 없으면 새로 생성, 있으면 세션 구분선만 추가
                AppLogger.shared.logNewSession()
                UNUserNotificationCenter.current().delegate = AppNotificationDelegate.shared
                TodoNotificationManager.shared.requestPermission()
                // 시작 ~2.5초 뒤 키보드 세션 프리웜 (즉시 실행 시 스크롤 먹통 방지)
                KeyboardPrewarmer.scheduleAfterLaunch()
                Task {
                    async let entitlements: Void = SubscriptionManager.shared.updatePurchasedProducts()
                    async let products: Void = SubscriptionManager.shared.loadProducts()
                    _ = await (entitlements, products)
                    evaluateSubscriptionState()
                    ReportNotificationManager.shared.rescheduleAll()
                }
                Task { @MainActor in
                    await RecurringTodoManager.shared.materializeDue()
                    NotionRelationLinker.shared.linkMissing()
                    PostponeStatsService.shared.purgeOrphans()
                    TimeBlockAlarmRefresher.shared.start()
                }
                UNUserNotificationCenter.current().getPendingNotificationRequests { requests in
                    print("[Notification] 📋 등록된 알림 수: \(requests.count)")
                    requests.forEach { print("[Notification] - \($0.identifier) \($0.trigger.debugDescription)") }
                }
            }
            .onOpenURL { url in
                if url.scheme == "todoreport" && url.host == "paywall" {
                    showPaywall = true
                } else if url.scheme == "todoreport" && url.host == "todo" {
                    MainTabCoordinator.shared.openTodoTabFromWidget()
                } else if url.scheme == "todoreport" && url.host == "timeblock" {
                    // 잠금화면 블록 표시(Live Activity)를 탭 — 끝난(✓) 표시는 내림 (니나 2026-12-13)
                    MainTabCoordinator.shared.openTimeBlockFromOutside()
                    TimeBlockLiveActivityManager.shared.dismissFinished()
                } else {
                    Task { @MainActor in
                        NotionAuthManager.shared.handleCallback(url: url)
                    }
                }
            }
            .sheet(isPresented: $showPlannerDowngrade) {
                PlannerDowngradeView {
                    showPlannerDowngrade = false
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
                    .presentationDragIndicator(.visible)
            }
            .preferredColorScheme(appColorScheme == "dark" ? .dark : appColorScheme == "light" ? .light : nil)
        }
        .modelContainer(PersistenceController.shared.container)
        .onChange(of: scenePhase) { _, newPhase in
            switch newPhase {
            case .background:
                AppForegroundCoordinator.shared.recordBackgroundEntry()
            case .active:
                AppForegroundCoordinator.shared.handleBecomeActive()
                Task {
                    await SubscriptionManager.shared.updatePurchasedProducts()
                    evaluateSubscriptionState()
                }
                presentWhatsNewPopupIfNeeded()
                ReportNotificationManager.shared.rescheduleAll()
                Task { @MainActor in SyncQueueManager.shared.processIfConnected() }
                Task { await DailyReportService().retryPendingNotionSync() }
                Task { @MainActor in NotionRelationLinker.shared.linkMissing() }
                Task {
                    if let plannerId = PlannerService.shared.selectedPlanner?.id {
                        await CategoryNotionSync.shared.syncCategoriesByName(plannerId: plannerId)
                    }
                }
                Task { @MainActor in
                    await RecurringTodoManager.shared.materializeDue()
                    await WidgetDataProvider.shared.refreshTodayFromStore()
                    TimeBlockAlarmRefresher.shared.refreshAll()
                }
            default:
                break
            }
        }
    }

    /// entitlement 갱신 후 구독·플래너 상태를 멱등적으로 점검한다.
    @MainActor
    private func evaluateSubscriptionState() {
        if SubscriptionManager.shared.isPro {
            PlannerService.shared.restoreAllPlanners()
            return
        }
        guard PlannerService.shared.activePlannerCount > 1 else { return }
        ReportNotificationManager.shared.cancelAll()
        showPlannerDowngrade = true
    }

    private func presentWhatsNewPopupIfNeeded() {
        guard let latest = whatsNewReleases.first, latest.showsPopup else { return }
        guard lastSeenWhatsNewVersion != latest.id else { return }
        showWhatsNewPopup = true
        MainTabCoordinator.shared.isWhatsNewPopupPresented = true
    }

    private func markLatestWhatsNewAsSeen() {
        guard let latest = whatsNewReleases.first else { return }
        lastSeenWhatsNewVersion = latest.id
    }
}
