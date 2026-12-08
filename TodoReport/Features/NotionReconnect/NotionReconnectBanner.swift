import SwiftUI

/// 투두 탭 맨 위 안내 줄: 노션 연결이 끊겼을 때만 (`NotionConnectionHealth`)
struct NotionReconnectBanner: View {
    let planner: Planner
    /// 지금 보고 있는 플래너가 아니면 어느 플래너인지 이름을 보여 준다
    var showsPlannerName: Bool = false

    private var health: NotionConnectionHealth { NotionConnectionHealth.shared }

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.title3)
                .foregroundStyle(Color.orange)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Group {
                    if showsPlannerName {
                        Text("'\(planner.name)' 플래너의 노션 연결이 끊겼어요")
                    } else {
                        Text("노션 연결이 끊겼어요")
                    }
                }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color(.label))
                Text("다시 연결하면 그동안 바뀐 할 일을 노션에 올려요.")
                    .font(.footnote)
                    .foregroundStyle(Color(.secondaryLabel))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            Button {
                health.reconnect(planner)
            } label: {
                if health.isReconnecting {
                    ProgressView()
                        .frame(height: 32)
                        .padding(.horizontal, 14)
                } else {
                    Text("다시 연결")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Color.white)
                        .padding(.horizontal, 14)
                        .frame(height: 32)
                        .background(AppTheme.shared.accent, in: Capsule())
                }
            }
            .buttonStyle(.plain)
            .disabled(health.isReconnecting)
        }
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

/// 다시 연결 결과 안내 창 (투두 탭·플래너 설정 공통)
struct NotionReconnectResultAlertModifier: ViewModifier {
    private var health: NotionConnectionHealth { NotionConnectionHealth.shared }

    func body(content: Content) -> some View {
        content
            .alert(
                "노션 연결",
                isPresented: Binding(
                    get: { health.resultMessage != nil },
                    set: { if !$0 { health.clearResultMessage() } }
                )
            ) {
                Button("확인", role: .cancel) { health.clearResultMessage() }
            } message: {
                Text(verbatim: health.resultMessage ?? "")
            }
    }
}

extension View {
    func notionReconnectResultAlert() -> some View {
        modifier(NotionReconnectResultAlertModifier())
    }
}
