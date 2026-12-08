import Foundation
import SwiftData

/// 노션 연결(열쇠) 상태.
/// - 같은 워크스페이스를 다른 기기·시뮬레이터에서 다시 연결하면 노션이 이 기기의 열쇠를 무효로 만든다 (401).
///   예전엔 아무 안내 없이 동기화만 멈췄고, 실패한 기록은 앱을 다시 켤 때 지워졌다
/// - 401을 받으면(`NotionAuthFailureNotice`) 먼저 열쇠 새로 받기를 한 번 해 보고, 안 되면 「끊김」으로 표시한다
/// - 「다시 연결」은 노션 로그인만 다시 해서 열쇠를 바꾼다. 할 일·리포트와 노션 페이지 연결은 그대로 둔다
///   (「노션 연결 해제」는 페이지 연결을 모두 지움 — 다시 연결하면 중복이 생김)
/// - 다시 연결·열쇠 새로 받기에 성공하면 밀린 변경을 노션에 다시 보낸다 (`SyncQueueManager.recoverAfterReconnect`)
@MainActor
@Observable
final class NotionConnectionHealth {
    static let shared = NotionConnectionHealth()

    /// 끊긴 연결 (워크스페이스 연결 id, 연결이 없는 예전 플래너는 "planner:" + 플래너 id). 앱을 다시 켜도 남게 저장
    private(set) var brokenKeys: Set<String> = []
    /// 다시 연결 결과 안내 (화면이 alert로 보여 주고 `clearResultMessage`)
    private(set) var resultMessage: String?
    private(set) var isReconnecting = false

    /// 이번 실행에서 열쇠 새로 받기를 해 본 연결 (같은 열쇠로 계속 401이 와도 한 번만)
    @ObservationIgnored private var refreshAttemptedKeys: Set<String> = []
    @ObservationIgnored private var refreshingKeys: Set<String> = []
    @ObservationIgnored private var observer: NSObjectProtocol?

    private static let storageKey = "notionBrokenConnectionKeys"

    private init() {
        brokenKeys = Set(UserDefaults.standard.stringArray(forKey: Self.storageKey) ?? [])
    }

    /// 앱 켤 때 1회
    func start() {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: NotionAuthFailureNotice.didFail,
            object: nil,
            queue: .main
        ) { note in
            guard let token = note.userInfo?[NotionAuthFailureNotice.tokenKey] as? String else { return }
            Task { @MainActor in
                NotionConnectionHealth.shared.handleUnauthorized(token: token)
            }
        }
    }

    // MARK: - 조회

    func isBroken(_ planner: Planner?) -> Bool {
        guard let planner, planner.isNotionConnected else { return false }
        return brokenKeys.contains(Self.key(for: planner))
    }

    /// 안내 줄에 보여 줄 끊긴 플래너: 지금 플래너가 끊겼으면 그것, 아니면 끊긴 다른 플래너 중 첫 번째
    /// (다른 플래너는 쓰기가 실패할 때 알아챔 — 선택 안 한 플래너도 사용자가 알 수 있게)
    func brokenPlannerToShow(selected: Planner?) -> Planner? {
        if let selected, isBroken(selected) { return selected }
        return PlannerService.shared.store.first { isBroken($0) }
    }

    func isBroken(plannerId: String?) -> Bool {
        guard let plannerId else { return false }
        return isBroken(PlannerService.shared.store.first { $0.id == plannerId })
    }

    func clearResultMessage() {
        resultMessage = nil
    }

    // MARK: - 401 받았을 때

    private func handleUnauthorized(token: String) {
        guard !token.isEmpty else { return }
        let planners = PlannerService.shared.store.filter { $0.isNotionConnected && $0.resolvedNotionToken == token }
        guard let planner = planners.first else { return }
        let key = Self.key(for: planner)
        guard !brokenKeys.contains(key), !refreshingKeys.contains(key) else { return }

        guard !refreshAttemptedKeys.contains(key), let refreshToken = planner.resolvedNotionRefreshToken else {
            markBroken(key)
            return
        }
        refreshAttemptedKeys.insert(key)
        refreshingKeys.insert(key)
        Task { @MainActor in
            defer { refreshingKeys.remove(key) }
            do {
                let response: RefreshResponse = try await APIClient.shared.post(
                    "/api/auth/notion/refresh",
                    body: RefreshRequest(refresh_token: refreshToken)
                )
                try await storeTokens(
                    for: planner,
                    accessToken: response.access_token,
                    refreshToken: response.refresh_token ?? refreshToken
                )
                AppLogger.shared.info("NotionConnection", "열쇠 새로 받기 성공 key:\(key)")
                recover(after: planner)
            } catch {
                AppLogger.shared.warn("NotionConnection", "열쇠 새로 받기 실패 key:\(key) \(error.localizedDescription)")
                markBroken(key)
            }
        }
    }

    // MARK: - 다시 연결

    /// 노션 로그인을 다시 해서 열쇠만 바꾼다. 같은 워크스페이스여야 한다
    func reconnect(_ planner: Planner) {
        guard !isReconnecting else { return }
        isReconnecting = true
        let expectedWorkspaceId = planner.notionWorkspaceConnectionId
            .flatMap { PlannerService.shared.notionWorkspaceConnection(id: $0)?.workspaceId }

        NotionAuthManager.shared.oAuthCancelledCompletion = { [weak self] in
            self?.isReconnecting = false
        }
        NotionAuthManager.shared.secondaryOAuthCompletion = { [weak self] token, refreshToken, workspaceId, workspaceName, botId in
            guard let self else { return }
            NotionAuthManager.shared.oAuthCancelledCompletion = nil
            if let expectedWorkspaceId, expectedWorkspaceId != workspaceId {
                isReconnecting = false
                // 고른 워크스페이스를 다른 플래너가 쓰고 있으면, 방금 그 열쇠가 바뀌었으니 새 열쇠를 저장해 그 플래너는 끊기지 않게
                if PlannerService.shared.store.contains(where: { other in
                    other.notionWorkspaceConnectionId
                        .flatMap { PlannerService.shared.notionWorkspaceConnection(id: $0)?.workspaceId } == workspaceId
                }) {
                    _ = try? PlannerService.shared.upsertNotionWorkspaceConnection(
                        workspaceId: workspaceId,
                        workspaceName: workspaceName,
                        accessToken: token,
                        refreshToken: refreshToken,
                        botId: botId
                    )
                }
                resultMessage = String(localized: "다른 노션 워크스페이스를 고르셨어요. 이 플래너가 연결된 워크스페이스로 다시 연결해 주세요.")
                AppLogger.shared.warn("NotionConnection", "다시 연결 - 워크스페이스 다름")
                return
            }
            Task { @MainActor in
                defer { self.isReconnecting = false }
                do {
                    let connectionId = try PlannerService.shared.upsertNotionWorkspaceConnection(
                        workspaceId: workspaceId,
                        workspaceName: workspaceName,
                        accessToken: token,
                        refreshToken: refreshToken,
                        botId: botId
                    )
                    if planner.notionWorkspaceConnectionId != connectionId {
                        // 예전(연결 기록 없는) 플래너는 이번에 워크스페이스 연결로 옮긴다
                        var updated = PlannerService.shared.store.first { $0.id == planner.id } ?? planner
                        updated.notionWorkspaceConnectionId = connectionId
                        updated.notionAccessToken = nil
                        updated.notionRefreshToken = nil
                        try await PlannerService.shared.savePlanner(updated)
                    }
                    AppLogger.shared.info("NotionConnection", "다시 연결 성공 planner:\(planner.id)")
                    self.refreshAttemptedKeys.remove(Self.key(for: planner))
                    self.recover(after: planner)
                    self.resultMessage = String(localized: "노션에 다시 연결했어요. 밀린 변경을 노션에 올리고 있어요.")
                } catch {
                    AppLogger.shared.error("NotionConnection", "다시 연결 저장 실패 \(error.localizedDescription)")
                    self.resultMessage = String(localized: "다시 연결하지 못했어요. 다시 시도해 주세요.")
                }
            }
        }
        NotionAuthManager.shared.startOAuth()
    }

    // MARK: - Private

    /// 같은 열쇠를 쓰는 플래너 모두 끊김 해제 + 밀린 변경 다시 보내기 + 노션에서 다시 받기
    private func recover(after planner: Planner) {
        let current = PlannerService.shared.store.first { $0.id == planner.id } ?? planner
        let token = current.resolvedNotionToken
        let affected = PlannerService.shared.store.filter {
            $0.isNotionConnected && ($0.id == current.id || ($0.resolvedNotionToken != nil && $0.resolvedNotionToken == token))
        }
        var keys = Set(affected.map { Self.key(for: $0) })
        keys.insert(Self.key(for: planner))
        brokenKeys.subtract(keys)
        save()
        SyncQueueManager.shared.recoverAfterReconnect(plannerIds: affected.map(\.id))
        NotificationCenter.default.post(name: NotionAuthFailureNotice.didRestore, object: nil)
    }

    private func storeTokens(for planner: Planner, accessToken: String, refreshToken: String?) async throws {
        if let connectionId = planner.notionWorkspaceConnectionId,
           let connection = PlannerService.shared.notionWorkspaceConnection(id: connectionId) {
            _ = try PlannerService.shared.upsertNotionWorkspaceConnection(
                workspaceId: connection.workspaceId,
                workspaceName: connection.workspaceName,
                accessToken: accessToken,
                refreshToken: refreshToken,
                botId: connection.botId
            )
        } else {
            var updated = PlannerService.shared.store.first { $0.id == planner.id } ?? planner
            updated.notionAccessToken = accessToken
            updated.notionRefreshToken = refreshToken
            try await PlannerService.shared.savePlanner(updated)
        }
    }

    private func markBroken(_ key: String) {
        guard !brokenKeys.contains(key) else { return }
        brokenKeys.insert(key)
        save()
        AppLogger.shared.warn("NotionConnection", "노션 연결 끊김 표시 key:\(key)")
    }

    private func save() {
        UserDefaults.standard.set(Array(brokenKeys), forKey: Self.storageKey)
    }

    private static func key(for planner: Planner) -> String {
        planner.notionWorkspaceConnectionId ?? "planner:" + planner.id
    }

    private struct RefreshRequest: Encodable {
        let refresh_token: String
    }

    private struct RefreshResponse: Decodable {
        let access_token: String
        let refresh_token: String?
    }
}

/// 서버가 노션 열쇠를 거절했다(401)는 신호. `APIClient`가 보내고 `NotionConnectionHealth`가 받는다
enum NotionAuthFailureNotice {
    static let didFail = Notification.Name("notionAuthDidFail")
    /// 다시 연결·열쇠 새로 받기 성공 (투두 탭이 노션에서 다시 받기)
    static let didRestore = Notification.Name("notionAuthDidRestore")
    static let tokenKey = "token"

    static func post(token: String) {
        NotificationCenter.default.post(name: didFail, object: nil, userInfo: [tokenKey: token])
    }
}
