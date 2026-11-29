import SwiftUI
import UIKit

/// 내보내기 이미지 종류
enum ReportImageStyle: Hashable {
    /// 한 장 하이라이트 (무료·기본)
    case highlight
    /// 요약 리포트 (Pro)
    case full
}

/// 저장·공유 이미지. 인스타그램·스레드 피드 세로(4:5)에 맞춘 고정 크기 → 1080×1350px로 저장
struct ReportImageView: View {
    static let size = CGSize(width: 360, height: 450)
    static let exportScale: CGFloat = 3

    let summary: ReportSummary
    let style: ReportImageStyle
    let review: String

    private var accent: Color { AppTheme.shared.accent }
    private var trimmedReview: String { review.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        Group {
            switch style {
            case .highlight: highlight
            case .full: full
            }
        }
        .padding(24)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .topLeading)
        .background {
            ZStack(alignment: .topTrailing) {
                Color.white
                Circle()
                    .fill(accent.opacity(0.1))
                    .frame(width: 220, height: 220)
                    .offset(x: 80, y: -100)
            }
        }
        .clipped()
        .environment(\.colorScheme, .light)
    }

    // MARK: - 하이라이트 (무료)

    private var highlight: some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            gap
            headline(summary.basicHeadline, size: 20)
            gap
            if summary.kind == .monthly {
                monthCalendar
                if !summary.basicSentences.isEmpty {
                    gap
                    Text(summary.basicSentences.joined(separator: "\n"))
                        .font(.system(size: 12))
                        .lineSpacing(3)
                        .foregroundStyle(Color.primary.opacity(0.8))
                        .lineLimit(3)
                        .minimumScaleFactor(0.85)
                }
            } else {
                weekRings
                if !summary.topCategories.isEmpty {
                    gap
                    categoryBars
                }
            }
            if !trimmedReview.isEmpty {
                gap
                reviewView
            }
            gap
            ringLegend
        }
    }

    // MARK: - 요약 리포트 (Pro)

    /// 공간이 모자라면 ① 「다음 달·주엔」 → ② 항목 줄을 뒤(우선순위 낮은 것)부터 뺀다
    private var full: some View {
        ViewThatFits(in: .vertical) {
            fullBody(lineCount: summary.lines.count, showsNext: true)
            ForEach(Array(stride(from: summary.lines.count, through: 0, by: -1)), id: \.self) { count in
                fullBody(lineCount: count, showsNext: false)
            }
        }
    }

    private func fullBody(lineCount: Int, showsNext: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            header
            gap
            headline(summary.fullHeadline, size: 19)
            if let pledge = summary.pledge {
                gap
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    Text("다짐").font(.system(size: 10, weight: .bold)).foregroundStyle(accent)
                    Text(pledge).font(.system(size: 11, weight: .medium)).lineLimit(1).minimumScaleFactor(0.8)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(accent.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
            gap
            tiles
            gap
            routines
            if lineCount > 0 {
                gap
                VStack(alignment: .leading, spacing: 5) {
                    ForEach(summary.lines.prefix(lineCount)) { line in
                        labeledLine(line.label, line.text)
                    }
                }
            }
            if !trimmedReview.isEmpty {
                gap
                reviewView
            }
            if showsNext {
                gap
                Text("\(Text(summary.nextLabel).bold()) · \(summary.nextText)")
                    .font(.system(size: 11))
                    .lineLimit(2)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemGray6), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private var tiles: some View {
        HStack(spacing: 6) {
            ForEach(summary.tiles) { tile in
                VStack(alignment: .leading, spacing: 1) {
                    Text(tile.label).font(.system(size: 9)).foregroundStyle(.secondary).lineLimit(1)
                    Text(tile.value).font(.system(size: 16, weight: .heavy)).lineLimit(1).minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemGray6).opacity(0.7), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            }
        }
    }

    /// 루틴은 요약 리포트에 항상 (니나 결정). 없으면 안내 한 줄
    @ViewBuilder
    private var routines: some View {
        if !summary.hasRoutines {
            labeledLine(String(localized: "루틴"), String(localized: "아직 루틴이 없어 · 반복 할 일에서 켜 보자"), muted: true)
        } else if summary.kind == .weekly {
            VStack(alignment: .leading, spacing: 4) {
                Text("루틴").font(.system(size: 10, weight: .bold)).foregroundStyle(accent)
                Grid(horizontalSpacing: 3, verticalSpacing: 5) {
                    GridRow {
                        Color.clear.frame(width: 50, height: 1)
                        ForEach(Array(summary.rings.enumerated()), id: \.offset) { _, ring in
                            Text(ring.label)
                                .font(.system(size: 9, weight: ring.isBest ? .heavy : .regular))
                                .foregroundStyle(ring.isBest ? Color.primary : Color.secondary)
                                .frame(maxWidth: .infinity)
                        }
                        Color.clear.frame(width: 28, height: 1)
                    }
                    ForEach(summary.routineRows) { row in
                        GridRow {
                            Text(row.title).font(.system(size: 10)).lineLimit(1).frame(width: 50, alignment: .leading)
                            ForEach(Array(row.marks.enumerated()), id: \.offset) { _, mark in
                                RoutineDayMark(status: mark, size: 12).frame(maxWidth: .infinity)
                            }
                            Text(row.keptText).font(.system(size: 9)).foregroundStyle(.secondary).frame(width: 28, alignment: .trailing)
                        }
                    }
                }
                if let more = summary.routineMoreText {
                    Text(more).font(.system(size: 9)).foregroundStyle(.secondary)
                }
            }
        } else {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(summary.routineLines.enumerated()), id: \.offset) { index, text in
                    labeledLine(index == 0 ? String(localized: "루틴") : "", text)
                }
                if let more = summary.routineMoreText {
                    labeledLine("", more, muted: true)
                }
            }
        }
    }

    // MARK: - 조각

    private var header: some View {
        VStack(alignment: .trailing, spacing: 2) {
            HStack(alignment: .center, spacing: 6) {
                Image("AppLogoPlain")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 22, height: 22)
                    .accessibilityHidden(true)
                Text("투두x리포트")
                    .font(.system(size: 13, weight: .heavy))
                Text(verbatim: summary.kind == .monthly ? "MONTHLY" : "WEEKLY")
                    .font(.system(size: 8, weight: .heavy))
                    .kerning(0.6)
                    .foregroundStyle(accent)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 2)
                    .overlay(RoundedRectangle(cornerRadius: 5, style: .continuous).strokeBorder(accent, lineWidth: 1))
                Spacer(minLength: 4)
                Text(summary.periodText)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            if let note = summary.progressNote {
                Text(note)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(accent)
                    .lineLimit(1)
            }
        }
    }

    /// 블록 사이 간격: 남는 공간을 고르게 나눔 (내용이 적어도 아래가 비지 않게)
    private var gap: some View {
        Spacer(minLength: 8)
    }

    private func headline(_ text: String, size: CGFloat) -> some View {
        Text(text)
            .font(.system(size: size, weight: .heavy))
            .lineSpacing(2)
            .lineLimit(3)
            .minimumScaleFactor(0.75)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var reviewView: some View {
        HStack(alignment: .center, spacing: 8) {
            Capsule()
                .fill(accent.opacity(0.6))
                .frame(width: 3, height: 14)
            Text(trimmedReview)
                .font(.system(size: 12))
                .foregroundStyle(Color.primary.opacity(0.75))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
    }

    private func labeledLine(_ label: String, _ text: String, muted: Bool = false) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(label)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(accent)
                .frame(width: 44, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
            Text(text)
                .font(.system(size: 11))
                .foregroundStyle(muted ? Color.secondary : Color.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
    }

    private var monthCalendar: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 7)
        return VStack(spacing: 4) {
            HStack(spacing: 3) {
                ForEach(Array(summary.weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol).font(.system(size: 9)).foregroundStyle(.secondary).frame(maxWidth: .infinity)
                }
            }
            LazyVGrid(columns: columns, spacing: 3) {
                ForEach(0..<summary.ringLeadingBlanks, id: \.self) { _ in Color.clear.frame(height: 31) }
                ForEach(summary.rings) { ring in
                    ZStack {
                        ringShape(ring, size: 30, lineWidth: 3)
                        Text(ring.label)
                            .font(.system(size: 10, weight: ring.isToday ? .heavy : .semibold))
                            .foregroundStyle(ring.isFuture ? Color(.tertiaryLabel) : Color.primary)
                    }
                    .frame(height: 31)
                }
            }
        }
    }

    private var weekRings: some View {
        HStack(spacing: 2) {
            ForEach(summary.rings) { ring in
                VStack(spacing: 5) {
                    ZStack {
                        ringShape(ring, size: 44, lineWidth: 4)
                        Text(ring.hasTodos ? ring.rate.formatted(.percent.precision(.fractionLength(0))) : "–")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(Color.primary.opacity(0.8))
                            .minimumScaleFactor(0.7)
                    }
                    Text(ring.label)
                        .font(.system(size: 11, weight: ring.isBest ? .heavy : .semibold))
                        .foregroundStyle(ring.isBest ? Color.primary : Color.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
    }

    private func ringShape(_ ring: ReportSummary.Ring, size: CGFloat, lineWidth: CGFloat) -> some View {
        ZStack {
            Circle()
                .strokeBorder(ring.isFuture ? Color(.systemGray3) : Color(.systemGray5),
                              style: StrokeStyle(lineWidth: lineWidth, dash: ring.isFuture ? [2, 2.5] : []))
            if !ring.isFuture, ring.hasTodos, ring.rate > 0 {
                Circle()
                    .inset(by: lineWidth / 2)
                    .trim(from: 0, to: ring.rate)
                    .stroke(accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
        }
        .frame(width: size, height: size)
    }

    private var categoryBars: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("많이 한 카테고리").font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
            ForEach(summary.topCategories) { bar in
                HStack(spacing: 8) {
                    Text(bar.name).font(.system(size: 11)).lineLimit(1).frame(width: 48, alignment: .leading)
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color(.systemGray6))
                            Capsule().fill(Color(hex: bar.colorHex)).frame(width: geo.size.width * min(bar.rate, 1))
                        }
                    }
                    .frame(height: 7)
                    Text(bar.rate.formatted(.percent.precision(.fractionLength(0))))
                        .font(.system(size: 11, weight: .bold))
                        .frame(width: 34, alignment: .trailing)
                }
            }
        }
    }

    private var ringLegend: some View {
        HStack(spacing: 6) {
            ZStack {
                Circle().strokeBorder(Color(.systemGray5), lineWidth: 2)
                Circle().inset(by: 1).trim(from: 0, to: 0.7).stroke(accent, style: StrokeStyle(lineWidth: 2, lineCap: .round)).rotationEffect(.degrees(-90))
            }
            .frame(width: 12, height: 12)
            Text("고리가 다 찬 날 = 할 일을 다 한 날")
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
        }
    }
}

/// 리포트 맨 아래 「리포트 내보내기」 창: 종류 고르기(하이라이트 무료 · 요약 리포트 Pro) + 미리보기 + 한 줄 리뷰 + 저장·공유 + 노션
struct ReportExportSheet: View {
    @Bindable var viewModel: ReportViewModel
    @Environment(\.dismiss) private var dismiss
    /// 0 = 하이라이트, 1 = 요약 리포트, 2 = 곧 추가돼요
    @State private var page = 0
    /// 체크한 장 (여러 장 한꺼번에 내보내기)
    @State private var selectedStyles: Set<ReportImageStyle> = [.highlight]
    @State private var shareItem: ShareImageItem?
    /// 공유 시트를 닫은 뒤 잠깐 보이는 알림
    @State private var toastMessage: String?
    @FocusState private var isReviewFocused: Bool
    /// 미리보기 전용 리뷰 (글자마다 다시 그리지 않게 잠깐 모았다가)
    @State private var previewReview = ""

    private var isPro: Bool { SubscriptionManager.shared.proDisplayState == .pro }
    private var accent: Color { AppTheme.shared.accent }
    /// 저장할 장 (순서 고정, 무료는 요약 리포트 제외)
    private var stylesToExport: [ReportImageStyle] {
        [ReportImageStyle.highlight, .full].filter { selectedStyles.contains($0) && ($0 != .full || isPro) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let summary = viewModel.exportSummary {
                        pager(summary)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("한 줄 리뷰")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                        TextField(
                            viewModel.selectedPeriod == .weekly ? LocalizedStringKey("이번 주를 한 줄로 남겨 볼래?") : LocalizedStringKey("이번 달을 한 줄로 남겨 볼래?"),
                            text: $viewModel.exportReview,
                            axis: .vertical
                        )
                        .lineLimit(1...3)
                        .focused($isReviewFocused)
                        .submitLabel(.done)
                        .onChange(of: viewModel.exportReview) { _, new in
                            // 한 줄 리뷰라 엔터 = 입력 끝내기
                            guard new.contains("\n") else { return }
                            viewModel.exportReview = new.replacingOccurrences(of: "\n", with: "")
                            isReviewFocused = false
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 11)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }

                    Button {
                        isReviewFocused = false
                        renderImages()
                    } label: {
                        Label(saveButtonTitle, systemImage: "square.and.arrow.up")
                            .font(.body.weight(.bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 50)
                            .background(
                                EllipticalGradient(
                        // 가운데 진한색 → 가장자리 살짝 연하게 (버튼 모양 따라 타원)
                        stops: [
                            .init(color: accent, location: 0),
                            .init(color: accent, location: 0.4),
                            .init(color: accent.mix(with: .white, by: 0.2), location: 1),
                        ],
                        center: .center,
                        startRadiusFraction: 0,
                        endRadiusFraction: 0.6
                    ),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous)
                            )
                            .opacity(stylesToExport.isEmpty ? 0.35 : 1)
                    }
                    .buttonStyle(.plain)
                    .disabled(stylesToExport.isEmpty)

                    Button {
                        Task { await viewModel.saveExportToNotion() }
                    } label: {
                        HStack(spacing: 8) {
                            Text("노션에 저장").font(.body.weight(.semibold))
                            if !isPro {
                                Text(verbatim: "Pro")
                                    .font(.caption2.weight(.bold))
                                    .foregroundStyle(accent)
                            }
                            Spacer()
                            if viewModel.isSavingToNotion {
                                ProgressView()
                            } else {
                                Text("완료율 · 별점 · 리뷰")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .foregroundStyle(.primary)
                        .padding(.horizontal, 16)
                        .frame(minHeight: 56)
                        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isSavingToNotion)

                    Text("인스타그램·스레드 피드 크기(4:5)로 저장돼. 한 줄 리뷰는 이미지에도, 노션 리뷰에도 들어가.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 4)

                }
                .padding(16)
            }
            .scrollDismissesKeyboard(.interactively)
            .tapToDismissKeyboard()
            .background(Color(.systemGroupedBackground))
            .navigationTitle("리포트 내보내기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("완료") { isReviewFocused = false }
                }
            }
            .sheet(item: $shareItem) { item in
                ActivityView(items: item.images) { activity, completed in
                    guard completed else { return }
                    if activity == .saveToCameraRoll {
                        showToast(item.images.count > 1
                                  ? String(localized: "사진 \(item.images.count)장을 저장했어")
                                  : String(localized: "사진에 저장했어"))
                    } else {
                        showToast(String(localized: "공유했어"))
                    }
                }
                .presentationDetents([.medium, .large])
            }
            .overlay(alignment: .top) {
                if let toastMessage {
                    Label(toastMessage, systemImage: "checkmark.circle.fill")
                        .font(.subheadline.weight(.semibold))
                        .padding(.horizontal, 16)
                        .padding(.vertical, 10)
                        .glassEffect(.regular, in: Capsule())
                        .padding(.top, 8)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }
            }
            .sensoryFeedback(.success, trigger: toastMessage) { _, new in new != nil }
            .sheet(isPresented: $viewModel.showExportPaywall, onDismiss: { viewModel.dismissExportPaywall() }) {
                PaywallView(message: viewModel.paywallMessage)
                    .presentationDetents([.large])
            }
            .alert("노션에 연결하시겠습니까?", isPresented: $viewModel.showExportNotionAlert) {
                Button("취소", role: .cancel) { viewModel.cancelExportNotionConnect() }
                Button("연결하기") { viewModel.confirmExportNotionConnect() }
            } message: {
                Text("노션에 연결하면 리포트를 노션에 저장할 수 있습니다.")
            }
            .alert("노션 저장 완료", isPresented: $viewModel.exportNotionSaved) {
                Button("확인") { viewModel.dismissExportNotionSaved() }
            } message: {
                Text("리포트를 노션에 저장했습니다.")
            }
            .alert("저장 실패", isPresented: Binding(
                get: { viewModel.exportNotionError != nil },
                set: { if !$0 { viewModel.dismissExportNotionError() } }
            )) {
                Button("확인") { viewModel.dismissExportNotionError() }
            } message: {
                Text(viewModel.exportNotionError ?? "")
            }
        }
        .task(id: viewModel.exportReview) {
            // 글자마다 미리보기를 다시 그리지 않게 잠깐 모았다가
            if !previewReview.isEmpty || viewModel.exportReview.isEmpty {
                try? await Task.sleep(for: .milliseconds(250))
            }
            guard !Task.isCancelled else { return }
            previewReview = viewModel.exportReview
        }
        .onDisappear { viewModel.saveExportReviewLocally() }
    }

    private var saveButtonTitle: LocalizedStringKey {
        let count = stylesToExport.count
        return count > 1 ? "이미지 \(count)장 저장 · 공유" : "이미지 저장 · 공유"
    }

    /// 카드 오른쪽 아래 체크 원 (사진 앱처럼 파란색). 무료의 요약 리포트는 자물쇠 → 구독 화면
    private func checkCircle(_ value: ReportImageStyle) -> some View {
        let isLocked = value == .full && !isPro
        let isOn = selectedStyles.contains(value) && !isLocked
        return Button {
            guard !isLocked else {
                viewModel.openExportPaywall()
                return
            }
            if isOn { selectedStyles.remove(value) } else { selectedStyles.insert(value) }
        } label: {
            ZStack {
                Circle()
                    .fill(isOn ? Color.blue : Color.black.opacity(0.18))
                Circle()
                    .strokeBorder(Color.white, lineWidth: 2)
                Image(systemName: isLocked ? "lock.fill" : "checkmark")
                    .font(.system(size: isLocked ? 11 : 12, weight: .bold))
                    .foregroundStyle(.white)
                    .opacity(isOn || isLocked ? 1 : 0)
            }
            .frame(width: 26, height: 26)
            .shadow(color: .black.opacity(0.15), radius: 2, y: 1)
            .padding(10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .sensoryFeedback(.selection, trigger: isOn)
        .accessibilityLabel(value == .full ? Text("요약 리포트") : Text("한 장 하이라이트"))
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    // MARK: - 스와이프 페이지

    /// 하이라이트 · 요약 리포트 · 곧 추가돼요 세 장을 옆으로 넘겨 봄. 체크한 장들이 저장됨
    private func pager(_ summary: ReportSummary) -> some View {
        VStack(spacing: 10) {
            TabView(selection: $page) {
                scaledPage(locked: false) {
                    ReportImageView(summary: summary, style: .highlight, review: previewReview)
                }
                .overlay(alignment: .bottomTrailing) { checkCircle(.highlight) }
                .tag(0)
                scaledPage(locked: !isPro) {
                    ReportImageView(summary: summary, style: .full, review: previewReview)
                }
                .overlay(alignment: .bottomTrailing) { checkCircle(.full) }
                .tag(1)
                scaledPage(locked: false) {
                    ComingSoonCardView(isPro: isPro)
                }
                .tag(2)
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .aspectRatio(ReportImageView.size.width / ReportImageView.size.height, contentMode: .fit)

            pageDots
        }
    }

    /// 360×450으로 그린 카드를 화면 폭에 맞춰 줄임. locked면 흐리게 + 「요약 리포트는 Pro」
    private func scaledPage<Content: View>(locked: Bool, @ViewBuilder content: () -> Content) -> some View {
        let card = content()
        return GeometryReader { geo in
            let scale = geo.size.width / ReportImageView.size.width
            card
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: geo.size.width, height: geo.size.height, alignment: .topLeading)
                .blur(radius: locked ? 3 : 0)
                .opacity(locked ? 0.5 : 1)
        }
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .overlay {
            if locked {
                VStack(spacing: 4) {
                    Text("요약 리포트는 Pro").font(.subheadline.weight(.bold))
                    Text("루틴·집중·패턴까지 한 장에").font(.caption).foregroundStyle(.secondary)
                }
                .padding(.horizontal, 18)
                .padding(.vertical, 14)
                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Color.primary.opacity(0.06), lineWidth: 1))
        .padding(.horizontal, 2)
    }

    /// 옆에 카드가 더 있음을 알려 주는 점
    private var pageDots: some View {
        HStack(spacing: 6) {
            ForEach(0..<3, id: \.self) { index in
                Capsule()
                    .fill(index == page ? Color.primary.opacity(0.8) : Color(.systemGray4))
                    .frame(width: index == page ? 16 : 6, height: 6)
            }
        }
        .animation(.snappy, value: page)
        .accessibilityHidden(true)
    }

    private func showToast(_ message: String) {
        withAnimation(.snappy) { toastMessage = message }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.snappy) { toastMessage = nil }
        }
    }

    /// 1080×1350px로 그려 공유 시트로 (사진에 저장 · 인스타그램 · 스레드 · 파일)
    @MainActor
    private func renderImages() {
        guard let summary = viewModel.exportSummary else { return }
        viewModel.saveExportReviewLocally()
        let images = stylesToExport.compactMap { style -> UIImage? in
            let renderer = ImageRenderer(content: ReportImageView(summary: summary, style: style, review: viewModel.exportReview))
            renderer.scale = ReportImageView.exportScale
            return renderer.uiImage
        }
        guard !images.isEmpty else { return }
        shareItem = ShareImageItem(images: images)
    }
}

private struct ShareImageItem: Identifiable {
    let id = UUID()
    let images: [UIImage]
}

/// UIKit 공유 시트
private struct ActivityView: UIViewControllerRepresentable {
    let items: [Any]
    /// (고른 동작, 끝까지 했는지) — 사진 저장이면 .saveToCameraRoll
    var onComplete: (UIActivity.ActivityType?, Bool) -> Void = { _, _ in }

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { activity, completed, _, _ in
            Task { @MainActor in onComplete(activity, completed) }
        }
        return controller
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

/// 내보내기 셋째 장: 앞으로 추가될 기능 예고 (Pro)
private struct ComingSoonCardView: View {
    let isPro: Bool

    private var accent: Color { AppTheme.shared.accent }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 8) {
                Text("곧 추가돼요")
                    .font(.system(size: 22, weight: .heavy))
                Text(verbatim: "Pro")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(accent, in: Capsule())
            }
            Text("리포트를 더 다양하게 남길 수 있어요")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .padding(.top, 6)

            Spacer(minLength: 16)

            VStack(spacing: 10) {
                row("book.closed.fill", "다이어리 크기", "A5로 저장해 다이어리에 붙이거나 A4로 인쇄")
                row("square.stack.3d.up.fill", "카드 골라 담기", "한 달 달력·루틴·패턴 중 원하는 카드만 모아서")
                row("paintpalette.fill", "디자인 고르기", "리포트 이미지 모양과 색을 골라서")
            }

            Spacer(minLength: 16)

            HStack(spacing: 6) {
                Image(systemName: "sparkles")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(accent)
                Text(isPro ? "Pro 구독 중이라 나오면 바로 쓸 수 있어요" : "Pro 구독에 함께 들어가요")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(24)
        .frame(width: ReportImageView.size.width, height: ReportImageView.size.height, alignment: .topLeading)
        .background {
            ZStack(alignment: .bottomLeading) {
                LinearGradient(colors: [accent.opacity(0.10), Color.white], startPoint: .top, endPoint: .bottom)
                Circle()
                    .fill(accent.opacity(0.08))
                    .frame(width: 200, height: 200)
                    .offset(x: -70, y: 80)
            }
        }
        .clipped()
        .environment(\.colorScheme, .light)
    }

    private func row(_ icon: String, _ title: LocalizedStringKey, _ detail: LocalizedStringKey) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 40, height: 40)
                .background(accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 14, weight: .bold))
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
        .accessibilityElement(children: .combine)
    }
}
