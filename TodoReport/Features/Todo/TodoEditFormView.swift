import SwiftUI

struct TodoEditFormView: View {
    @Binding var title: String
    @Binding var memo: String
    @Binding var categoryId: String?
    @Binding var date: Date?
    @Binding var showDatePicker: Bool
    @Binding var scheduledTime: Date?
    @Binding var alarmOffset: Int?
    @Binding var recurrenceRule: RecurrenceRule?
    @Binding var recurrenceEndDate: Date?
    @Binding var recurrenceCount: Int?
    let categories: [Category]
    var autoFocus: Bool = true
    /// 이미 있는 반복 할 일이면 그 반복 id (루틴 스위치용)
    var recurrenceSeriesId: String? = nil
    var scrollToAnchor: ((String) -> Void)? = nil

    private var localizedCalendar: Calendar { AppCalendar.localized }

    @State private var showTimePicker = false
    @State private var timePickerValue: Date = .now
    @State private var showCustomAlarmInput = false
    @State private var customAlarmNumber = 30
    @State private var customAlarmNumberText = "30"
    @State private var customAlarmUnit = 0
    @FocusState private var isCustomAlarmNumberFocused: Bool

    private static let datePickerAnchor = "todoEditDatePicker"
    /// 알림 직접 입력 단위. 「시간」「일」은 다른 뜻(Time·Sun) 키와 겹쳐서 따로 키를 둔다
    private static var unitNames: [String] {
        [
            String(localized: "alarm.unit.minute", defaultValue: "분"),
            String(localized: "alarm.unit.hour", defaultValue: "시간"),
            String(localized: "alarm.unit.day", defaultValue: "일"),
            String(localized: "alarm.unit.week", defaultValue: "주"),
            String(localized: "alarm.unit.month", defaultValue: "개월"),
        ]
    }
    private static let unitMultipliers = [1, 60, 1440, 10080, 43200]
    private static let alarmPresetOffsets = [0, 5, 10, 15, 30, 60, 120, 1440, 2880, 10080]

    private var datePickerSelection: Binding<Date> {
        Binding(
            get: { date ?? Calendar.current.startOfDay(for: .now) },
            set: { date = $0 }
        )
    }

    var body: some View {
        Section {
            AutoFocusTextField(
                text: $title,
                placeholder: String(localized: "할 일"),
                textStyle: .title3,
                autoFocus: autoFocus,
                axis: .vertical
            )

            TextField("메모", text: $memo, axis: .vertical)
                .lineLimit(3...6)
        }

        Section {
            // 카테고리
            Picker("카테고리", selection: $categoryId) {
                Text("없음").foregroundStyle(.secondary).tag(Optional<String>.none)
                ForEach(categories) { category in
                    Text(category.name).foregroundStyle(.secondary).tag(Optional(category.id))
                }
            }
            .pickerStyle(.menu)
            .tint(.secondary)
            .simultaneousGesture(TapGesture().onEnded { resignKeyboard() })

            // 날짜
            HStack {
                Button {
                    resignKeyboard()
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    withAnimation {
                        if date == nil {
                            date = Calendar.current.startOfDay(for: .now)
                        }
                        showDatePicker.toggle()
                    }
                } label: {
                    HStack {
                        Text("날짜").foregroundStyle(.primary)
                        Spacer()
                        if let date {
                            Text(date.formatted(date: .abbreviated, time: .omitted))
                                .foregroundStyle(.primary)
                                .font(.subheadline)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Color(.systemGray6), in: Capsule())
                        } else {
                            Text("없음")
                                .foregroundStyle(.secondary)
                        }
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                if date != nil {
                    Button {
                        withAnimation { clearDate() }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.body)
                            .foregroundStyle(Color(.tertiaryLabel))
                    }
                    .buttonStyle(.plain)
                }
            }

            if showDatePicker {
                DatePicker("", selection: datePickerSelection, displayedComponents: .date)
                    .datePickerStyle(.graphical)
                    .labelsHidden()
                    .tint(AppTheme.shared.accent)
                    .environment(\.calendar, localizedCalendar)
                    .id(Self.datePickerAnchor)
                    .onChange(of: date) { _, newDate in
                        guard let newDate else { return }
                        scheduledTime = TodoScheduledTime.aligning(
                            scheduledTime,
                            toDay: newDate
                        )
                    }
            }

            if let day = date {
                // 시간
                HStack {
                    Button {
                        resignKeyboard()
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        withAnimation {
                            if scheduledTime == nil {
                                var comps = Calendar.current.dateComponents([.year, .month, .day], from: day)
                                comps.hour = 9
                                comps.minute = 0
                                let defaultTime = Calendar.current.date(from: comps) ?? day
                                scheduledTime = defaultTime
                                timePickerValue = defaultTime
                                showTimePicker = true
                            } else {
                                timePickerValue = scheduledTime ?? day
                                showTimePicker.toggle()
                            }
                        }
                    } label: {
                        HStack {
                            Text("시간").foregroundStyle(.primary)
                            Spacer()
                            if let st = scheduledTime {
                                Text(st, format: .dateTime.hour().minute())
                                    .foregroundStyle(.secondary)
                            } else {
                                Text("없음").foregroundStyle(.secondary)
                            }
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)

                    if scheduledTime != nil {
                        Button {
                            withAnimation { clearTime() }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.body)
                                .foregroundStyle(Color(.tertiaryLabel))
                        }
                        .buttonStyle(.plain)
                    } else {
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }

                if showTimePicker {
                    HStack {
                        Button("없음") {
                            withAnimation { clearTime() }
                        }
                        .foregroundStyle(.secondary)
                        .buttonStyle(.borderless)
                        Spacer()
                        Button("완료") {
                            let cal = Calendar.current
                            var comps = cal.dateComponents([.year, .month, .day], from: day)
                            let timeComps = cal.dateComponents([.hour, .minute], from: timePickerValue)
                            comps.hour = timeComps.hour
                            comps.minute = timeComps.minute
                            if let confirmed = cal.date(from: comps) {
                                scheduledTime = confirmed
                            }
                            withAnimation { showTimePicker = false }
                        }
                        .tint(AppTheme.shared.accent)
                        .fontWeight(.semibold)
                        .buttonStyle(.borderless)
                    }

                    DatePicker(
                        "",
                        selection: $timePickerValue,
                        displayedComponents: .hourAndMinute
                    )
                    .datePickerStyle(.wheel)
                    .labelsHidden()
                    .tint(AppTheme.shared.accent)
                    .environment(\.calendar, localizedCalendar)
                }
            }

            if date != nil, scheduledTime != nil {
                Picker("알림", selection: Binding(
                    get: { alarmPickerSelection },
                    set: { value in
                        resignKeyboard()
                        if value == Optional(-1) {
                            let multipliers = Self.unitMultipliers
                            if let offset = alarmOffset,
                               let index = multipliers.indices.reversed().first(where: { offset % multipliers[$0] == 0 }),
                               (1...999).contains(offset / multipliers[index]) {
                                customAlarmNumber = offset / multipliers[index]
                                customAlarmUnit = index
                            } else {
                                customAlarmNumber = 30
                                customAlarmUnit = 0
                                alarmOffset = 30
                            }
                            showCustomAlarmInput = true
                        } else {
                            alarmOffset = value
                            showCustomAlarmInput = false
                        }
                    }
                )) {
                    Text("없음").foregroundStyle(.secondary).tag(Optional<Int>.none)
                    Text("정시").foregroundStyle(.secondary).tag(Optional(0))
                    Text("5분 전").foregroundStyle(.secondary).tag(Optional(5))
                    Text("10분 전").foregroundStyle(.secondary).tag(Optional(10))
                    Text("15분 전").foregroundStyle(.secondary).tag(Optional(15))
                    Text("30분 전").foregroundStyle(.secondary).tag(Optional(30))
                    Text("1시간 전").foregroundStyle(.secondary).tag(Optional(60))
                    Text("2시간 전").foregroundStyle(.secondary).tag(Optional(120))
                    Text("1일 전").foregroundStyle(.secondary).tag(Optional(1440))
                    Text("2일 전").foregroundStyle(.secondary).tag(Optional(2880))
                    Text("1주 전").foregroundStyle(.secondary).tag(Optional(10080))
                    if let offset = alarmOffset, !Self.alarmPresetOffsets.contains(offset) {
                        Text(customLabel(offset)).foregroundStyle(.secondary).tag(Optional(offset))
                    }
                    Text("직접 입력").foregroundStyle(.secondary).tag(Optional(-1))
                }
                .pickerStyle(.menu)
                .tint(.secondary)
                .simultaneousGesture(TapGesture().onEnded { resignKeyboard() })

                if showCustomAlarmInput {
                    HStack {
                        Button("없음") {
                            clearAlarm()
                        }
                        .foregroundStyle(.secondary)
                        .buttonStyle(.borderless)
                        Spacer()
                        Button("완료") {
                            if let number = Int(customAlarmNumberText), (1...999).contains(number) {
                                customAlarmNumberText = String(number)
                            } else {
                                customAlarmNumberText = String(customAlarmNumber)
                            }
                            isCustomAlarmNumberFocused = false
                            resignKeyboard()
                            withAnimation { showCustomAlarmInput = false }
                        }
                        .tint(AppTheme.shared.accent)
                        .fontWeight(.semibold)
                        .buttonStyle(.borderless)
                    }

                    HStack(spacing: 0) {
                        TextField(
                            "",
                            text: Binding(
                                get: { customAlarmNumberText },
                                set: { newValue in
                                    let clipped = String(newValue.filter { $0.isASCII && ("0"..."9").contains($0) }.prefix(3))
                                    customAlarmNumberText = clipped
                                    guard let number = Int(clipped), (1...999).contains(number) else { return }
                                    customAlarmNumber = number
                                    updateCustomAlarm()
                                }
                            )
                        )
                        .keyboardType(.numberPad)
                        .multilineTextAlignment(.center)
                        .focused($isCustomAlarmNumberFocused)
                        .font(.title2)
                        .frame(maxWidth: .infinity)
                        .accessibilityLabel("알림")

                        Picker("", selection: $customAlarmUnit) {
                            ForEach(0..<Self.unitNames.count, id: \.self) { i in
                                Text(Self.unitNames[i]).tag(i)
                            }
                        }
                        .pickerStyle(.wheel)
                        .frame(maxWidth: .infinity)
                        .clipped()
                    }
                    .frame(height: 150)
                    .onChange(of: customAlarmUnit) { _, _ in updateCustomAlarm() }
                    .onAppear {
                        customAlarmNumberText = String(customAlarmNumber)
                        Task { @MainActor in
                            isCustomAlarmNumberFocused = true
                        }
                    }
                }
            }
        } footer: {
            if date != nil, scheduledTime != nil {
                Text("알림은 이 기기에만 저장돼요. 앱을 다시 설치하거나 기기를 바꾸면 다시 설정해 주세요.")
            }
        }

        RecurrenceSettingsSection(
            recurrenceRule: $recurrenceRule,
            recurrenceEndDate: $recurrenceEndDate,
            recurrenceCount: $recurrenceCount,
            date: $date,
            seriesId: recurrenceSeriesId,
            scrollToAnchor: scrollToAnchor
        )
        .onChange(of: showDatePicker) { _, shown in
            guard shown else { return }
            scrollToAnchor?(Self.datePickerAnchor)
        }
    }

    // MARK: - Private

    private var alarmPickerSelection: Int? {
        if showCustomAlarmInput { return Optional(-1) }
        guard let offset = alarmOffset else { return nil }
        return offset
    }

    private func resignKeyboard() {
        UIApplication.shared.sendAction(
            #selector(UIResponder.resignFirstResponder),
            to: nil, from: nil, for: nil
        )
    }

    private func clearDate() {
        date = nil
        scheduledTime = nil
        alarmOffset = nil
        recurrenceRule = nil
        recurrenceEndDate = nil
        recurrenceCount = nil
        showDatePicker = false
        showTimePicker = false
        showCustomAlarmInput = false
    }

    private func clearTime() {
        withAnimation {
            scheduledTime = nil
            alarmOffset = nil
            showTimePicker = false
            showCustomAlarmInput = false
        }
    }

    private func clearAlarm() {
        withAnimation {
            alarmOffset = nil
            showCustomAlarmInput = false
        }
    }

    private func selectPreset(_ offset: Int?) {
        alarmOffset = offset
        showCustomAlarmInput = false
    }

    private func updateCustomAlarm() {
        alarmOffset = customAlarmNumber * Self.unitMultipliers[customAlarmUnit]
    }

    private func alarmLabel(_ offset: Int?) -> String {
        guard let offset else { return "없음" }
        switch offset {
        case 0:     return "정시"
        case 5:     return "5분 전"
        case 10:    return "10분 전"
        case 15:    return "15분 전"
        case 30:    return "30분 전"
        case 60:    return "1시간 전"
        case 120:   return "2시간 전"
        case 1440:  return "1일 전"
        case 2880:  return "2일 전"
        case 10080: return "1주 전"
        default:    return customLabel(offset)
        }
    }

    private func customLabel(_ minutes: Int) -> String {
        if minutes % 43200 == 0 { return String(localized: "\(minutes / 43200)개월 전") }
        if minutes % 10080 == 0 { return String(localized: "\(minutes / 10080)주 전") }
        if minutes % 1440 == 0  { return String(localized: "\(minutes / 1440)일 전") }
        if minutes % 60 == 0    { return String(localized: "\(minutes / 60)시간 전") }
        return String(localized: "\(minutes)분 전")
    }
}
