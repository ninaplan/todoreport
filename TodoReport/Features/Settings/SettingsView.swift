import SwiftUI
import SwiftData
import MessageUI
import UserNotifications

// MARK: - 설정 뷰

struct SettingsView: View {
    let onAccountDeleted: () -> Void

    private var planners: [Planner] { PlannerService.shared.store }
    @State private var subscriptionManager = SubscriptionManager.shared
    private var isPro: Bool { subscriptionManager.isPro }

    @AppStorage("startWeekday") private var startWeekday = "월"
    @AppStorage(MainTabCoordinator.launchTabKey) private var launchTab = "todo"
    @AppStorage("appColorScheme") private var appColorScheme: String = "system"
    @State private var notificationAuthStatus: UNAuthorizationStatus = .notDetermined
    @State private var showAddPlannerSheet = false
    @State private var paywallSheet: PaywallSheet?
    @State private var activeMailSheet: SupportMailKind? = nil
    @State private var showFeedbackForm = false
    @State private var restoreAlertMessage: String?
    @State private var isRestoringSubscription = false
    @State private var settingsViewModel: SettingsViewModel
    @Environment(\.modelContext) private var modelContext

    init(onAccountDeleted: @escaping () -> Void = {}) {
        self.onAccountDeleted = onAccountDeleted
        _settingsViewModel = State(initialValue: SettingsViewModel(onAccountDeleted: onAccountDeleted))
    }

    var body: some View {
        @Bindable var vm = settingsViewModel
        List {
            subscriptionSection
            plannersSection
            globalSettingsSection
            supportSection
            appInfoSection
            Section {
                Button("구독 복원") {
                    Task { await restoreSubscription() }
                }
                .frame(maxWidth: .infinity, alignment: .center)
                .foregroundStyle(.secondary)
                .disabled(isRestoringSubscription)
            }
            accountDeletionSection
            #if DEBUG
            DebugDeveloperOptionsSection()
            #endif
        }
        .navigationTitle("설정")
        .overlay {
            if vm.isDeletingAccount {
                ZStack {
                    Color.black.opacity(0.25).ignoresSafeArea()
                    ProgressView("삭제 중...")
                        .padding(24)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
        .sheet(isPresented: $showAddPlannerSheet) {
            PlannerAddView()
                .presentationDragIndicator(.visible)
                .presentationDetents([.large])
        }
        .sheet(item: $paywallSheet) { _ in
            PaywallView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .sheet(item: $activeMailSheet) { kind in
            SupportMailView(kind: kind)
        }
        .sheet(isPresented: $showFeedbackForm) {
            SafariView(url: URL(string: "https://paperlog.notion.site/1aea0117a683440ea5f1432e4842a9ba")!)
        }
        .alert("구독 복원", isPresented: Binding(
            get: { restoreAlertMessage != nil },
            set: { if !$0 { restoreAlertMessage = nil } }
        )) {
            Button("확인", role: .cancel) { restoreAlertMessage = nil }
        } message: {
            Text(restoreAlertMessage ?? "")
        }
        .alert("데이터 및 계정 삭제", isPresented: $vm.showDeleteAccountAlert) {
            Button("취소", role: .cancel) { settingsViewModel.cancelDeleteAccount() }
            Button("계속") { settingsViewModel.confirmDeleteAccountWarning() }
        } message: {
            Text("앱의 모든 투두·리포트·플래너·노션 연결 정보가 삭제돼요. 노션에 저장된 페이지는 삭제되지 않아요.")
        }
        .alert("정말 삭제할까요?", isPresented: $vm.showDeleteAccountFinalAlert) {
            Button("취소", role: .cancel) { settingsViewModel.cancelDeleteAccount() }
            Button("삭제하기", role: .destructive) {
                Task { await settingsViewModel.performDeleteAccount(context: modelContext) }
            }
        } message: {
            Text("이 작업은 되돌릴 수 없어요.")
        }
        .alert("삭제 실패", isPresented: Binding(
            get: { vm.deleteAccountError != nil },
            set: { if !$0 { settingsViewModel.dismissDeleteAccountError() } }
        )) {
            Button("확인") { settingsViewModel.dismissDeleteAccountError() }
        } message: {
            Text(vm.deleteAccountError ?? "")
        }
        .task {
            let settings = await UNUserNotificationCenter.current().notificationSettings()
            notificationAuthStatus = settings.authorizationStatus
            await subscriptionManager.loadProducts()
        }
    }

    // MARK: - 구독

    private var subscriptionSection: some View {
        Section("구독") {
            Button {
                if isPro {
                    Task { await subscriptionManager.showManageSubscriptions() }
                } else {
                    paywallSheet = PaywallSheet()
                }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "crown.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(isPro ? AppTheme.shared.accent : Color(.tertiaryLabel))
                    if isPro {
                        Text("Pro 플랜")
                            .foregroundStyle(.primary)
                        Spacer()
                        if let expirationText = subscriptionManager.expirationDateText {
                            Text("\(expirationText) 만료")
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Text("Pro로 업그레이드하기")
                            .foregroundStyle(.primary)
                        Spacer()
                    }
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(Color(.tertiaryLabel))
                }
            }
            .tint(.primary)
        }
    }

    private func restoreSubscription() async {
        isRestoringSubscription = true
        defer { isRestoringSubscription = false }
        do {
            try await subscriptionManager.restorePurchases()
            restoreAlertMessage = subscriptionManager.isPro
                ? String(localized: "구독을 복원했어요.")
                : String(localized: "복원할 구독이 없어요.")
        } catch {
            AppLogger.shared.error("SettingsView", "restorePurchases 실패: \(error)")
            #if DEBUG
            restoreAlertMessage = String(localized: "복원 실패: \(error.localizedDescription)")
            #else
            restoreAlertMessage = String(localized: "복원 중 오류가 발생했어요. 다시 시도해 주세요.")
            #endif
        }
    }

    // MARK: - 플래너

    private var plannersSection: some View {
        Section("플래너") {
            if planners.count <= 1 {
                singlePlannerContent
            } else {
                multiPlannerContent
            }
        }
    }

    @ViewBuilder
    private var singlePlannerContent: some View {
        if let planner = planners.first {
            NavigationLink {
                PlannerDetailView(planner: planner)
            } label: {
                PlannerRow(planner: planner)
            }
            .disabled(planner.isReadOnly)
            .opacity(planner.isReadOnly ? 0.4 : 1.0)
        }
        addPlannerButton
    }

    @ViewBuilder
    private var multiPlannerContent: some View {
        if let selected = PlannerService.shared.selectedPlanner {
            NavigationLink {
                PlannerDetailView(planner: selected)
            } label: {
                PlannerRow(planner: selected)
            }
            .disabled(selected.isReadOnly)
            .opacity(selected.isReadOnly ? 0.4 : 1.0)
        }
        NavigationLink {
            PlannerManagementView()
        } label: {
            PlannerManagementEntryRow(planners: planners)
        }
    }

    private var addPlannerButton: some View {
        Button {
            guard isPro else { paywallSheet = PaywallSheet(); return }
            showAddPlannerSheet = true
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "plus.circle.fill")
                    .foregroundStyle(isPro ? AppTheme.shared.accent : .secondary)
                Text("플래너 추가")
                    .foregroundStyle(isPro ? AppTheme.shared.accent : .secondary)
                if !isPro { ProBadge() }
            }
        }
    }

    // MARK: - 환경 설정

    private var globalSettingsSection: some View {
        Section {
            Picker("시작 화면", selection: $launchTab) {
                Text("투두").tag("todo")
                Text("타임블록").tag(MainTabCoordinator.launchTabTimeline)
            }
            .tint(.secondary)

            Picker("시작 요일", selection: $startWeekday) {
                Text("일요일").tag("일")
                Text("월요일").tag("월")
            }
            .tint(.secondary)
            .onChange(of: startWeekday) { _, _ in
                ReportNotificationManager.shared.rescheduleAll()
            }

            Picker("외관", selection: $appColorScheme) {
                Text("시스템").tag("system")
                Text("라이트 모드").tag("light")
                Text("다크 모드").tag("dark")
            }
            .tint(.secondary)

            Button {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            } label: {
                LabeledContent("언어") {
                    HStack(spacing: 4) {
                        Text(currentLanguageDisplayName)
                            .foregroundStyle(.secondary)
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .foregroundStyle(.primary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
                UIApplication.shared.open(url)
            } label: {
                LabeledContent("알림") {
                    HStack(spacing: 4) {
                        Text(notificationAuthStatus.displayText)
                            .foregroundStyle(notificationAuthStatus == .denied ? .red : .secondary)
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .foregroundStyle(.primary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            // 리포트에서 연속 달성을 빼면서 「연속 달성 기준」 대신 포인트 컬러 설정 (2026-11-24)
            NavigationLink {
                AccentColorSettingsView()
            } label: {
                LabeledContent("포인트 컬러") {
                    Circle()
                        .fill(AppTheme.shared.accent)
                        .frame(width: 18, height: 18)
                }
            }
        } header: {
            Text("환경 설정")
        }
    }

    private var currentLanguageDisplayName: String {
        let code = Locale.current.language.languageCode?.identifier
            ?? Locale.preferredLanguages.first.flatMap {
                Locale.Language(identifier: $0).languageCode?.identifier
            }
            ?? "ko"
        return Locale.current.localizedString(forLanguageCode: code) ?? code
    }

    // MARK: - 계정 삭제

    private var accountDeletionSection: some View {
        Section {
            Button(role: .destructive) {
                settingsViewModel.requestDeleteAccount()
            } label: {
                Text("데이터 및 계정 삭제")
                    .frame(maxWidth: .infinity, alignment: .center)
            }
        } footer: {
            Text("투두, 리포트, 플래너, 노션 연결 정보가 모두 삭제돼요. 노션에 저장된 페이지는 삭제되지 않고 노션에서 직접 관리할 수 있어요.")
        }
    }

    // MARK: - 고객지원

    private var supportSection: some View {
        Section("고객지원") {
            Link(destination: URL(string: "https://nock.kr/privacy")!) {
                LabeledContent("개인정보처리방침") {
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(.primary)
            }
            Link(destination: URL(string: "https://nock.kr/terms")!) {
                LabeledContent("이용약관") {
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(.primary)
            }
            Button {
                activeMailSheet = .errorReport
            } label: {
                LabeledContent("오류신고") {
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(.primary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Button {
                showFeedbackForm = true
            } label: {
                LabeledContent("피드백 및 기능 제안") {
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .foregroundStyle(.primary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .tint(.primary)
    }

    // MARK: - 앱 정보

    private var appInfoSection: some View {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-"
        return Section("앱 정보") {
            if let changelogURL = URL(string: "https://www.nock.kr/changelog") {
                Link(destination: changelogURL) {
                    LabeledContent("업데이트 내역") {
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .foregroundStyle(.primary)
                }
            }
            LabeledContent("버전") {
                Text(version).foregroundStyle(.secondary)
            }
        }
        .tint(.primary)
    }
}

// MARK: - 플래너 관리 진입 행 (아이콘 스택)

private struct PlannerManagementEntryRow: View {
    let planners: [Planner]

    private let iconSize: CGFloat = 28
    private let overlap: CGFloat = 10
    private let maxVisible = 4

    private var overflowCount: Int {
        max(0, planners.count - maxVisible)
    }

    private var visiblePlanners: [Planner] {
        Array(planners.prefix(maxVisible))
    }

    private var stackWidth: CGFloat {
        let count = visiblePlanners.count + (overflowCount > 0 ? 1 : 0)
        guard count > 0 else { return iconSize }
        return iconSize + CGFloat(count - 1) * (iconSize - overlap)
    }

    var body: some View {
        HStack(spacing: 12) {
            ZStack(alignment: .leading) {
                ForEach(Array(visiblePlanners.enumerated()), id: \.element.id) { index, planner in
                    PlannerIconView(
                        iconType: planner.iconType,
                        iconImageData: planner.iconImageData,
                        colorHex: planner.colorHex,
                        size: iconSize
                    )
                    .overlay {
                        Circle()
                            .strokeBorder(Color(.systemBackground), lineWidth: 2)
                    }
                    .offset(x: CGFloat(index) * (iconSize - overlap))
                }
                if overflowCount > 0 {
                    Text("+\(overflowCount)")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(width: iconSize, height: iconSize)
                        .background(Circle().fill(Color(.systemGray5)))
                        .overlay {
                            Circle()
                                .strokeBorder(Color(.systemBackground), lineWidth: 2)
                        }
                        .offset(x: CGFloat(visiblePlanners.count) * (iconSize - overlap))
                }
            }
            .frame(width: stackWidth, height: iconSize, alignment: .leading)

            Text("플래너 관리")
                .foregroundStyle(.primary)
            Spacer()
        }
    }
}

// MARK: - 노션 배지

struct NotionBadge: View {
    var body: some View {
        Image(systemName: "n.square.fill")
            .symbolRenderingMode(.palette)
            .foregroundStyle(.white, .black)
            .font(.system(size: 16, weight: .bold))
    }
}

// MARK: - 설정 페이월 시트 아이템

private struct PaywallSheet: Identifiable {
    let id = UUID()
}

// MARK: - 고객지원 메일 종류

enum SupportMailKind: Identifiable {
    case errorReport
    case feedback

    var id: Self { self }

    var subject: String {
        switch self {
        case .errorReport: return String(localized: "투두리포트 오류 신고")
        case .feedback:    return String(localized: "피드백 및 기능 제안")
        }
    }

    var bodyPrefix: String {
        switch self {
        case .errorReport:
            return String(localized: "아래에 증상이나 재현 방법을 적어 주세요:") + "\n\n\n"
        case .feedback:
            return String(localized: "아래에 피드백이나 기능 제안 내용을 적어 주세요:") + "\n\n\n"
        }
    }

    var includesLogs: Bool {
        switch self {
        case .errorReport: return true
        case .feedback:    return false
        }
    }
}

// MARK: - 오류 신고 / 피드백 메일

import UIKit

struct SupportMailView: UIViewControllerRepresentable {
    let kind: SupportMailKind
    @Environment(\.dismiss) private var dismiss

    func makeUIViewController(context: Context) -> MFMailComposeViewController {
        let mail = MFMailComposeViewController()
        mail.mailComposeDelegate = context.coordinator
        mail.setToRecipients(["nockcreator@gmail.com"])
        mail.setSubject(kind.subject)

        let version  = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
        let build    = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
        let device   = UIDevice.current.model
        let os       = UIDevice.current.systemVersion
        let locale   = Locale.current.identifier
        let timezone = TimeZone.current.identifier

        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .medium
        formatter.locale = Locale(identifier: "ko_KR")
        formatter.timeZone = TimeZone(identifier: "Asia/Seoul")
        let timestamp = formatter.string(from: Date())

        // 줄마다 따로 붙임 (긴 + 연결은 Swift 컴파일 시간 초과 위험)
        let appVersionLabel = String(localized: "앱 버전")
        let deviceLabel = String(localized: "기기")
        let localeLabel = String(localized: "로케일")
        let timezoneLabel = String(localized: "시간대")
        let timestampLabel = String(localized: "타임스탬프")
        var body = kind.bodyPrefix
        body += "---\nDebug info:\n"
        body += "- \(appVersionLabel): \(version) (\(build))\n"
        body += "- \(deviceLabel): \(device), iOS \(os)\n"
        body += "- \(localeLabel): \(locale)\n"
        body += "- \(timezoneLabel): \(timezone)\n"
        body += "- \(timestampLabel): \(timestamp)\n"

        if kind.includesLogs {
            let logContent: String
            if let url = AppLogger.shared.exportLogFileURL(),
               let content = try? String(contentsOf: url, encoding: .utf8) {
                logContent = content
            } else {
                logContent = String(localized: "(로그 없음)")
            }
            let logLabel = String(localized: "로그")
            body += "\n---\n\(logLabel):\n\(logContent)"
        }

        mail.setMessageBody(body, isHTML: false)
        return mail
    }

    func updateUIViewController(_ uvc: MFMailComposeViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(dismiss: dismiss) }

    class Coordinator: NSObject, MFMailComposeViewControllerDelegate {
        let dismiss: DismissAction
        init(dismiss: DismissAction) { self.dismiss = dismiss }
        func mailComposeController(_ controller: MFMailComposeViewController,
                                   didFinishWith result: MFMailComposeResult,
                                   error: Error?) {
            dismiss()
        }
    }
}

// MARK: - UNAuthorizationStatus 표시 텍스트

private extension UNAuthorizationStatus {
    var displayText: String {
        switch self {
        case .authorized, .provisional, .ephemeral: return String(localized: "허용됨")
        case .denied:                                return String(localized: "거부됨")
        default:                                     return String(localized: "설정 안 됨")
        }
    }
}
