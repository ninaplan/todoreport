import SwiftUI

/// 월간 리포트 맨 위 「이번 달 다짐」 한 줄. 시트 없이 그 자리에서 쓰고 고친다
struct MonthlyPledgeCard: View {
    @State private var viewModel: MonthlyPledgeViewModel
    @FocusState private var isFocused: Bool

    init(plannerId: String?, period: DateInterval, isCurrentMonth: Bool, isReadOnly: Bool) {
        let parts = Calendar.current.dateComponents([.year, .month], from: period.start)
        _viewModel = State(initialValue: MonthlyPledgeViewModel(
            plannerId: plannerId,
            year: parts.year ?? 0,
            month: parts.month ?? 0,
            isCurrentMonth: isCurrentMonth,
            isReadOnly: isReadOnly
        ))
    }

    var body: some View {
        @Bindable var vm = viewModel
        VStack(alignment: .leading, spacing: 8) {
            Label(viewModel.isCurrentMonth ? LocalizedStringKey("이번 달 다짐") : LocalizedStringKey("이달의 다짐"), systemImage: "flag")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)

            if viewModel.showsInlineInput {
                input(text: $vm.draft)
            } else if let pledge = viewModel.pledge {
                Button { startEditing() } label: {
                    Text(pledge)
                        .font(.body.weight(.medium))  // 카드 제목보다 한 단계 연하게
                        .foregroundStyle(Color.primary.opacity(0.85))
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isReadOnly)
                .accessibilityHint(viewModel.isReadOnly ? Text(verbatim: "") : Text("탭해서 고치기"))
            } else {
                Button { startEditing() } label: {
                    Text("다짐 없이 지나간 달이야")
                        .font(.subheadline)
                        .foregroundStyle(Color(.tertiaryLabel))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(viewModel.isReadOnly)
            }
        }
        .padding(16)
        .reportCard()
        .onChange(of: isFocused) { _, focused in
            if !focused { viewModel.commit() }
        }
    }

    private func input(text: Binding<String>) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            TextField(
                viewModel.isCurrentMonth ? LocalizedStringKey("이번 달 다짐을 써 볼래?") : LocalizedStringKey("이 달 다짐을 남겨 볼래?"),
                text: text
            )
            .font(.body.weight(.medium))
            .focused($isFocused)
            .submitLabel(.done)
            .onSubmit { viewModel.commit() }
            // 다짐을 탭해 고칠 때는 입력 칸이 생긴 뒤에 포커스 (바로 주면 칸이 없어 무시됨)
            .onAppear { if viewModel.isEditing { isFocused = true } }

            if isFocused || !viewModel.draft.isEmpty {
                // 한글 조합 중에 글자를 자르면 입력이 깨져서, 넘으면 빨갛게만 보여 주고 저장할 때 자른다
                Text(verbatim: "\(viewModel.draft.count)/\(MonthlyPledgeService.maxLength)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(viewModel.isOverLimit ? Color.red : Color(.tertiaryLabel))
                Button("저장") {
                    viewModel.commit()
                    isFocused = false
                }
                .font(.subheadline.weight(.semibold))
                .disabled(viewModel.draft.trimmingCharacters(in: .whitespaces).isEmpty && viewModel.pledge == nil)
            }
        }
    }

    private func startEditing() {
        viewModel.beginEditing()
    }
}
