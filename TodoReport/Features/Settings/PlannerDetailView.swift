import SwiftUI
import PhotosUI

struct PlannerDetailView: View {
    private let plannerId: String
    private let initialPlanner: Planner
    // PlannerService.shared는 @Observable — store 변경 시 자동 re-render
    private var currentPlanner: Planner {
        PlannerService.shared.store.first(where: { $0.id == plannerId }) ?? initialPlanner
    }
    @Environment(\.dismiss) private var dismiss
    @State private var name: String
    @State private var selectedIconType: String?
    @State private var selectedIconImageData: Data?
    @State private var photoItem: PhotosPickerItem?
    @State private var showIconSheet = false
    @State private var showResetNotionAlert = false
    @State private var showMigrationModeAlert = false
    @State private var showMigrationSheet = false
    @State private var selectedMigrationMode: PlannerMigrationViewModel.SyncMode?
    @State private var showPlannerDeleteAlert = false

    private var canDeletePlanner: Bool {
        PlannerService.shared.store.count > 1
    }

    private static let sfSymbols: [String] = [
        // 플래너/학습/업무
        "book.fill", "doc.text.fill", "pencil", "note.text", "briefcase.fill", "graduationcap.fill",
        // 일상/생활
        "house.fill", "heart.fill", "star.fill", "fork.knife", "figure.run",
        // 기타
        "brain.head.profile", "dumbbell.fill", "bicycle", "leaf.fill",
        "chart.line.uptrend.xyaxis", "clock.fill", "flag.fill",
        "cart.fill", "car.fill", "creditcard.fill",
        "music.note", "paintbrush.fill", "camera.fill", "gamecontroller.fill"
    ]

    init(planner: Planner) {
        self.plannerId = planner.id
        self.initialPlanner = planner
        _name = State(initialValue: planner.name)
        _selectedIconType = State(initialValue: planner.iconType)
        _selectedIconImageData = State(initialValue: planner.iconImageData)
    }

    var body: some View {
        List {
            if currentPlanner.isReadOnly {
                Section {
                    HStack {
                        Image(systemName: "lock.fill")
                        Text("읽기 전용 플래너예요. Pro를 구독하면 다시 쓸 수 있어요.")
                            .font(.caption)
                    }
                    .foregroundStyle(.secondary)
                }
            }
            profileHeaderSection
            basicSection
            if currentPlanner.isNotionConnected {
                notionSection
            } else {
                connectNotionSection
            }
            if canDeletePlanner {
                deletePlannerSection
            }
        }
        .disabled(currentPlanner.isReadOnly)
        .navigationTitle("플래너 설정")
        .notionReconnectResultAlert()
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button("저장") { Task { await savePlanner(); dismiss() } }
                    .toolbarPrimaryActionStyle(isEnabled: !currentPlanner.isReadOnly)
                    .disabled(currentPlanner.isReadOnly)
            }
        }
        .sheet(isPresented: $showIconSheet) {
            iconPickerSheet
                .presentationDragIndicator(.visible)
        }
        .fullScreenCover(isPresented: $showMigrationSheet) {
            PlannerMigrationView(planner: currentPlanner, mode: selectedMigrationMode ?? .uploadToNotion)
        }
        .alert("로컬 데이터를 어떻게 할까요?", isPresented: $showMigrationModeAlert) {
            Button("노션에 함께 저장하기") { confirmUploadToNotion() }
            Button("버리고 시작하기", role: .destructive) { confirmDiscardLocal() }
            Button("취소", role: .cancel) { cancelMigrationMode() }
        } message: {
            Text("노션에 연결하면 노션 데이터가 앱에 연결돼요.")
        }
        .onChange(of: photoItem) { _, item in
            guard let item else { return }
            Task {
                if let data = try? await item.loadTransferable(type: Data.self) {
                    selectedIconType = "photo"
                    selectedIconImageData = data
                }
            }
        }
        .alert("노션 연결 해제", isPresented: $showResetNotionAlert) {
            Button("취소", role: .cancel) { }
            Button("해제", role: .destructive) {
                Task { await PlannerService.shared.resetNotionConnection(for: currentPlanner); dismiss() }
            }
        } message: {
            Text("노션 연결이 끊어지고, 이 플래너는 로컬 플래너로 바뀌어요. 투두·리포트 데이터는 그대로 남아요.")
        }
        .alert("플래너 삭제", isPresented: $showPlannerDeleteAlert) {
            Button("취소", role: .cancel) { showPlannerDeleteAlert = false }
            Button("삭제", role: .destructive) {
                Task { await deletePlanner() }
            }
        } message: {
            Text(currentPlanner.deleteConfirmationMessage)
        }
    }

    // MARK: - 프로필 헤더

    private var profileHeaderSection: some View {
        Section {
            HStack(spacing: 16) {
                Button { showIconSheet = true } label: {
                    ZStack(alignment: .bottomTrailing) {
                        PlannerIconView(
                            iconType: selectedIconType,
                            iconImageData: selectedIconImageData,
                            colorHex: currentPlanner.colorHex,
                            size: 64
                        )
                        Image(systemName: "pencil.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(AppTheme.shared.accent)
                            .background(Color(.systemBackground), in: Circle())
                    }
                }
                .buttonStyle(.plain)

                VStack(alignment: .leading, spacing: 3) {
                    Text(name.isEmpty ? currentPlanner.name : name)
                        .font(.headline)
                    Text(currentPlanner.isNotionConnected ? "Notion 연결됨" : "기기에 저장")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
            .padding(.vertical, 6)
        }
    }

    // MARK: - 기본 (이름·카테고리·별점을 제목 없는 한 칸으로)

    private var basicSection: some View {
        Section {
            LabeledContent("플래너 이름") {
                TextField("플래너 이름", text: $name)
                    .multilineTextAlignment(.trailing)
            }
            NavigationLink { CategoryView(plannerId: plannerId) } label: { Text("카테고리 관리") }
            // 「별점」 대신 보일 이름. 오른쪽에 지금 이름(기본이면 「별점」)
            NavigationLink {
                RatingLabelEditView(plannerId: plannerId)
            } label: {
                LabeledContent("별점 이름") {
                    Text(verbatim: RatingLabel.title(RatingLabel.normalized(currentPlanner.ratingLabel)))
                }
            }
            // 투두 탭 ⋯ 메뉴와 같은 값 (`PostponeStatsSetting`)
            Toggle("미룬 할 일 통계에 포함", isOn: Binding(
                get: { PostponeStatsSetting.shared.isEnabled(plannerId: plannerId) },
                set: { PostponeStatsSetting.shared.setEnabled($0, plannerId: plannerId) }
            ))
        } footer: {
            Text("「미룬 할 일 통계에 포함」을 켜면 다른 날로 미룬 할 일을 원래 날의 못 한 일로 세요.")
        }
    }

    // MARK: - 아이콘 선택 시트

    private var iconPickerSheet: some View {
        NavigationStack {
            List {
                Section {
                    PhotosPicker(selection: $photoItem, matching: .images) {
                        Label("사진에서 선택", systemImage: "photo")
                            .foregroundStyle(.primary)
                    }
                    if selectedIconType != nil {
                        Button("아이콘 제거", role: .destructive) {
                            selectedIconType = nil
                            selectedIconImageData = nil
                            showIconSheet = false
                        }
                    }
                } header: {
                    Text("사진")
                }

                Section {
                    iconSymbolGrid
                } header: {
                    Text("SF Symbol")
                }
            }
            .navigationTitle("아이콘 선택")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("완료") { showIconSheet = false }
                        .toolbarPrimaryActionStyle()
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private var iconSymbolGrid: some View {
        let columns = Array(repeating: GridItem(.flexible()), count: 6)
        return LazyVGrid(columns: columns, spacing: 14) {
            ForEach(Self.sfSymbols, id: \.self) { symbol in
                Button {
                    selectedIconType = symbol
                    selectedIconImageData = nil
                    showIconSheet = false
                } label: {
                    let isSelected = selectedIconType == symbol
                    ZStack {
                        Circle()
                            .fill(isSelected ? AppTheme.shared.accent : Color(.systemGray5))
                            .frame(width: 44, height: 44)
                        Image(systemName: symbol)
                            .font(.system(size: 18))
                            .foregroundStyle(isSelected ? .white : .secondary)
                    }
                }
                .buttonStyle(.plain)
                .animation(.easeInOut(duration: 0.12), value: selectedIconType)
            }
        }
        .padding(.vertical, 4)
    }

    // MARK: - 노션 설정 (연결된 플래너)

    private var notionSection: some View {
        Section {
            NavigationLink {
                PlannerNotionSettingsView(planner: currentPlanner, scope: .todo)
            } label: { Text("투두 DB") }
            NavigationLink {
                PlannerNotionSettingsView(planner: currentPlanner, scope: .report)
            } label: { Text("리포트 DB") }
            // 열쇠만 바꾼다 (할 일·리포트와 노션 페이지 연결은 그대로)
            Button {
                NotionConnectionHealth.shared.reconnect(currentPlanner)
            } label: {
                HStack {
                    Text("노션 다시 연결")
                    if NotionConnectionHealth.shared.isBroken(currentPlanner) {
                        Spacer()
                        Text("연결 끊김")
                            .font(.footnote)
                            .foregroundStyle(Color.orange)
                    }
                }
            }
            .disabled(NotionConnectionHealth.shared.isReconnecting)
            Button(role: .destructive) {
                showResetNotionAlert = true
            } label: {
                Text("노션 연결 해제")
            }
        } header: {
            Text("노션 설정")
        } footer: {
            Text("동기화가 멈췄을 때는 「노션 다시 연결」을 눌러 주세요. 할 일과 노션 페이지 연결은 그대로예요. 노션 화면에서 이 플래너 페이지를 꼭 선택해 주세요.")
        }
    }

    // MARK: - 노션 연결 (로컬 플래너)

    private var connectNotionSection: some View {
        Section {
            Button {
                showMigrationModeAlert = true
            } label: {
                HStack {
                    Image(systemName: "arrow.up.forward.app")
                    Text("노션 플래너와 연결하기")
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .foregroundStyle(AppTheme.shared.accent)
            }
            .buttonStyle(.plain)
        } header: {
            Text("Notion 연동")
        } footer: {
            Text("로컬 데이터를 Notion과 연결해요")
        }
    }

    // MARK: - 플래너 삭제

    private var deletePlannerSection: some View {
        Section {
            Button(role: .destructive) {
                showPlannerDeleteAlert = true
            } label: {
                Text("플래너 삭제")
                    .frame(maxWidth: .infinity, alignment: .center)
            }
            .listRowBackground(Color.clear)
        }
    }

    // MARK: - Migration Mode Alert

    private func cancelMigrationMode() {
        showMigrationModeAlert = false
    }

    private func confirmUploadToNotion() {
        selectedMigrationMode = .uploadToNotion
        showMigrationSheet = true
    }

    private func confirmDiscardLocal() {
        selectedMigrationMode = .importFromNotion
        showMigrationSheet = true
    }

    // MARK: - Helpers

    private func savePlanner() async {
        var updated = currentPlanner
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        updated.name = trimmed.isEmpty ? currentPlanner.name : trimmed
        updated.iconType = selectedIconType
        updated.iconImageData = selectedIconImageData
        try? await PlannerService.shared.savePlanner(updated)
    }

    private func deletePlanner() async {
        showPlannerDeleteAlert = false
        try? await PlannerService.shared.deletePlanner(currentPlanner)
        dismiss()
    }
}
