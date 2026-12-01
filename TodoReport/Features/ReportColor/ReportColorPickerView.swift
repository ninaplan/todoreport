import SwiftUI

/// 리포트 색 고르기 창: 카테고리 색 고르기와 같은 팔레트(세트 탭 + 12색 + 커스텀) + 「기본으로 되돌리기」
struct ReportColorPickerView: View {
    let kind: ReportColorKind

    @Environment(\.dismiss) private var dismiss
    @State private var setId: String

    private var store: ReportColorStore { ReportColorStore.shared }
    private var customStore: CategoryCustomColorStore { CategoryCustomColorStore.shared }

    init(kind: ReportColorKind) {
        self.kind = kind
        let hex = ReportColorStore.shared.hex(kind)
        _setId = State(initialValue: CategoryColorSet.setId(containing: hex) ?? CategoryColorSet.customId)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    CategoryColorSetPicker(
                        selectedHex: store.hex(kind),
                        setId: setId,
                        onSelectSet: { setId = $0 },
                        onSelect: { store.set($0, for: kind) },
                        onAddCustom: { customStore.add($0) },
                        onRemoveCustom: { customStore.remove($0) }
                    )

                    if store.customHex(kind) != nil {
                        Button("기본으로 되돌리기") {
                            store.reset(kind)
                            setId = CategoryColorSet.setId(containing: store.hex(kind)) ?? CategoryColorSet.customId
                        }
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .buttonStyle(.borderless)
                        .frame(maxWidth: .infinity)
                    }
                }
                .padding(20)
            }
            .navigationTitle(kind.pickerTitle)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium])
    }
}
