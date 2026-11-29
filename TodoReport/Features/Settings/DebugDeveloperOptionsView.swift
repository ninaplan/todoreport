#if DEBUG
import SwiftUI

struct DebugDeveloperOptionsSection: View {
    @State private var inputURL = BackendBaseURL.overrideValue ?? ""
    @State private var queueCounts: (pending: Int, processing: Int, failed: Int) = (0, 0, 0)
    @State private var showPaywallPreview = false
    @State private var showGhostCleanupAlert = false

    var body: some View {
        Group {
            Section {
                LabeledContent("pending") {
                    Text("\(queueCounts.pending)")
                }
                LabeledContent("processing") {
                    Text("\(queueCounts.processing)")
                }
                LabeledContent("failed") {
                    Text("\(queueCounts.failed)")
                }
                Button("새로고침") {
                    refreshQueueCounts()
                }
                Button("큐 상세 로그 출력") {
                    SyncQueueManager.shared.debugDumpQueueItems()
                }
                Button("유령 데이터 점검") {
                    GhostDataDiagnostics.dump()
                }
                Button("정리 대상 미리보기") {
                    GhostDataDiagnostics.previewCleanup()
                }
                Button("유령 데이터 정리 실행") {
                    showGhostCleanupAlert = true
                }
            } header: {
                Text("동기화 큐 상태")
            }

            Section {
                LabeledContent("현재 URL") {
                    Text(BackendBaseURL.resolved)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.trailing)
                }

                TextField("백엔드 URL", text: $inputURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)

                Button("적용") {
                    BackendBaseURL.applyOverride(inputURL)
                }

                Button("프로덕션으로 초기화") {
                    BackendBaseURL.resetToProduction()
                    inputURL = ""
                }
                .foregroundStyle(.secondary)

                Button("업데이트 팝업·안내 다시 보기") {
                    resetWhatsNewAndHints()
                }

                Button("페이월 미리보기") {
                    showPaywallPreview = true
                }

                Toggle("무료로 보기", isOn: Binding(
                    get: { SubscriptionManager.shared.debugForceFree },
                    set: { SubscriptionManager.shared.setDebugForceFree($0) }
                ))
            } header: {
                Text("개발자 옵션")
            } footer: {
                Text("URL을 변경한 뒤에는 앱을 완전히 종료한 후 다시 실행해야 적용됩니다. 업데이트 팝업은 앱을 백그라운드에 두었다가 다시 열면 표시됩니다. 「무료로 보기」를 켜면 구독 중이어도 무료처럼 동작하고, 플래너가 2개 이상이면 다음에 앱을 열 때 플래너 선택 창이 뜹니다. 끄면 다음에 앱을 열 때 원래대로 돌아옵니다. 안내 말풍선은 탭을 이동했다가 돌아오거나 앱을 다시 열면 표시됩니다.")
            }
        }
        .onAppear {
            refreshQueueCounts()
        }
        .sheet(isPresented: $showPaywallPreview) {
            PaywallView()
                .presentationDetents([.large])
                .presentationDragIndicator(.visible)
        }
        .alert("유령 데이터 정리", isPresented: $showGhostCleanupAlert) {
            Button("취소", role: .cancel) {}
            Button("정리", role: .destructive) {
                GhostDataDiagnostics.cleanup()
            }
        } message: {
            Text("종료일이 시작일보다 앞선 시리즈의 이후 할일을 로컬에서만 삭제합니다. 노션에는 반영되지 않습니다.")
        }
    }

    private static let whatsNewAndHintKeys = [
        "lastSeenWhatsNewVersion",
        "hasSeenInlineEditHint",
        "hasSeenCalendarOpenHint",
        "hasSeenCalendarMoveHint",
        "hasSeenCalendarNotionFetchHint",
        "hasSeenDailyReportExpandHint_v2",
        "hasSeenSearchTabHint",
        "hasSeenRatingLabelHint",
    ]

    private func resetWhatsNewAndHints() {
        for key in Self.whatsNewAndHintKeys {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    private func refreshQueueCounts() {
        queueCounts = SyncQueueManager.shared.pendingQueueCounts
    }
}
#endif
