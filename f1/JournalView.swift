import SwiftUI
import SwiftData

struct JournalView: View {
    @EnvironmentObject private var app: AppViewModel
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \JournalRecord.date, order: .reverse) private var journalRecords: [JournalRecord]
    @Query(sort: \CheckinRecord.date, order: .reverse) private var checkinRecords: [CheckinRecord]
    private let journalStore = JournalStoreViewModel()

    @State private var displayedMonth = Date()
    @State private var showJumpToDatePicker = false
    @State private var jumpToDate = Date()

    @State private var dayPendingReflectPrompt: Date?
    @State private var reflectEditorDate: Date?
    @State private var reflectDraft = ""
    @State private var showReflectEditor = false

    /// 阅读已保存感想：`Identifiable` 每次新开用新 `id`，避免 sheet 复用导致内容闪现旧数据
    private struct ReflectionReadTarget: Identifiable {
        let id = UUID()
        let date: Date
        let content: String
    }

    @State private var readSheetTarget: ReflectionReadTarget?
    /// 阅读页关闭后是否要打开编辑页（重新记录）
    @State private var pendingRerecordAfterReadDismiss: (date: Date, draft: String)?

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                header

                CalendarMonthView(
                    month: $displayedMonth,
                    journalRecords: journalRecords,
                    checkinRecords: checkinRecords,
                    modeRawValue: app.mode.rawValue,
                    showJumpToDatePicker: $showJumpToDatePicker,
                    jumpToDate: $jumpToDate,
                    onDayTap: handleDayTap(_:),
                    onPreviousMonth: {
                        displayedMonth = calendar.date(byAdding: .month, value: -1, to: displayedMonth) ?? displayedMonth
                    },
                    onNextMonth: {
                        displayedMonth = calendar.date(byAdding: .month, value: 1, to: displayedMonth) ?? displayedMonth
                    }
                )
                .id("calendar")

                CozeBuddyJournalCard()
            }
            .padding(.vertical)
        }
        .onAppear {
            YuanAssistantLaunch.prepare()
        }
        .confirmationDialog(
            "是否记录当天感想？",
            isPresented: reflectPromptPresented,
            titleVisibility: .visible
        ) {
            Button("是") {
                if let d = dayPendingReflectPrompt {
                    reflectEditorDate = d
                    reflectDraft = ""
                    showReflectEditor = true
                }
                dayPendingReflectPrompt = nil
            }
            Button("否", role: .cancel) {
                dayPendingReflectPrompt = nil
            }
        } message: {
            Text("感想仅保存在当前模式「\(app.modeConfig.title)」，与其它模式互不影响。")
        }
        .sheet(isPresented: $showReflectEditor, onDismiss: { reflectEditorDate = nil }) {
            if let date = reflectEditorDate {
                ReflectionEditorSheet(
                    date: date,
                    modeTitle: app.modeConfig.title,
                    text: $reflectDraft,
                    onCancel: {
                        showReflectEditor = false
                    },
                    onSave: {
                        journalStore.saveReflection(
                            context: modelContext,
                            mode: app.mode,
                            content: reflectDraft,
                            date: date
                        )
                        app.showToast("已保存当天感想")
                        showReflectEditor = false
                    }
                )
            }
        }
        .sheet(item: $readSheetTarget, onDismiss: {
            if let pending = pendingRerecordAfterReadDismiss {
                reflectEditorDate = pending.date
                reflectDraft = pending.draft
                pendingRerecordAfterReadDismiss = nil
                showReflectEditor = true
            }
        }) { target in
            ReflectionReadSheet(
                date: target.date,
                content: target.content,
                modeTitle: app.modeConfig.title,
                onContinue: {
                    pendingRerecordAfterReadDismiss = nil
                    readSheetTarget = nil
                },
                onRerecord: {
                    pendingRerecordAfterReadDismiss = (target.date, target.content)
                    readSheetTarget = nil
                }
            )
        }
        .sheet(isPresented: $showJumpToDatePicker) {
            VStack(spacing: 18) {
                Text("跳转到年月")
                    .font(.headline.bold())
                DatePicker(
                    "选择日期",
                    selection: $jumpToDate,
                    displayedComponents: [.date]
                )
                .datePickerStyle(.graphical)
                .labelsHidden()
                .onAppear {
                    jumpToDate = displayedMonth
                }

                HStack(spacing: 12) {
                    Button("取消", role: .cancel) {
                        showJumpToDatePicker = false
                    }
                    .buttonStyle(.bordered)

                    Button("跳转") {
                        let yearMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: jumpToDate)) ?? jumpToDate
                        displayedMonth = yearMonth
                        showJumpToDatePicker = false
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
            .presentationDetents([.medium, .large])
        }
        .navigationTitle("日记")
    }

    private var reflectPromptPresented: Binding<Bool> {
        Binding(
            get: { dayPendingReflectPrompt != nil },
            set: { if !$0 { dayPendingReflectPrompt = nil } }
        )
    }

    private var calendar: Calendar { Calendar.current }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("\(app.modeConfig.title)日记 📓").font(.title2.bold())
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal)
    }

    private func journalRecord(for date: Date) -> JournalRecord? {
        journalRecords.first { Calendar.current.isDate($0.date, inSameDayAs: date) && $0.belongsTo(mode: app.mode) }
    }

    private func reflectionText(for date: Date) -> String? {
        guard let record = journalRecord(for: date) else { return nil }
        let t = record.content.trimmingCharacters(in: .whitespacesAndNewlines)
        return t.isEmpty ? nil : t
    }

    private func handleDayTap(_ date: Date) {
        let cal = Calendar.current
        let todayStart = cal.startOfDay(for: Date())
        let dayStart = cal.startOfDay(for: date)
        if dayStart > todayStart {
            app.showToast("当天再来吧，弟兄")
            return
        }

        if let text = reflectionText(for: date) {
            modelContext.processPendingChanges()
            let payload = ReflectionReadTarget(date: date, content: text)
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                readSheetTarget = payload
            }
            return
        }
        dayPendingReflectPrompt = date
    }
}

// MARK: - 感想编辑 / 阅读

private struct ReflectionEditorSheet: View {
    let date: Date
    let modeTitle: String
    @Binding var text: String
    let onCancel: () -> Void
    let onSave: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text(date.formatted(date: .complete, time: .omitted))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("模式：\(modeTitle)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextEditor(text: $text)
                    .font(.body)
                    .scrollContentBackground(.hidden)
                    .padding(8)
                    .background(Color(uiColor: .secondarySystemBackground))
                    .cornerRadius(12)
            }
            .padding()
            .navigationTitle("记录感想")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") {
                        onCancel()
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") {
                        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                        guard !trimmed.isEmpty else { return }
                        onSave()
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct ReflectionReadSheet: View {
    let date: Date
    let content: String
    let modeTitle: String
    let onContinue: () -> Void
    let onRerecord: () -> Void

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(date.formatted(date: .complete, time: .omitted))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        Text("模式：\(modeTitle)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(content)
                            .font(.body)
                            .lineSpacing(4)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                }

                Divider()

                VStack(spacing: 10) {
                    Text("接下来要做什么？")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 12) {
                        Button {
                            onContinue()
                        } label: {
                            Text("继续")
                                .font(.body.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)

                        Button {
                            onRerecord()
                        } label: {
                            Text("重新记录")
                                .font(.body.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
                .background(Color(uiColor: .secondarySystemBackground))
            }
            .navigationTitle("当天感想")
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

// MARK: - 月历

struct CalendarMonthView: View {
    @Binding var month: Date
    let journalRecords: [JournalRecord]
    let checkinRecords: [CheckinRecord]
    let modeRawValue: String
    @Binding var showJumpToDatePicker: Bool
    @Binding var jumpToDate: Date
    let onDayTap: (Date) -> Void
    let onPreviousMonth: () -> Void
    let onNextMonth: () -> Void

    private let calendar = Calendar.current

    private var monthDates: [Date?] {
        let startOfMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) ?? month
        let firstWeekdayIndex = calendar.component(.weekday, from: startOfMonth) - calendar.firstWeekday
        let leadingEmptyDays = (firstWeekdayIndex + 7) % 7
        guard let range = calendar.range(of: .day, in: .month, for: month) else { return [] }

        let dates = range.compactMap { day in
            calendar.date(byAdding: .day, value: day - 1, to: startOfMonth)
        }
        return Array(repeating: nil, count: leadingEmptyDays) + dates.map(Optional.some)
    }

    private func journal(for date: Date) -> JournalRecord? {
        journalRecords.first { calendar.isDate($0.date, inSameDayAs: date) && ($0.modeRawValue ?? AddictionMode.nofap.rawValue) == modeRawValue }
    }

    /// 当日该模式下所有打卡（支持同日多条破戒记录）
    private func checkins(on date: Date) -> [CheckinRecord] {
        checkinRecords.filter { calendar.isDate($0.date, inSameDayAs: date) && ($0.modeRawValue ?? AddictionMode.nofap.rawValue) == modeRawValue }
    }

    private func backgroundColor(for date: Date) -> Color {
        let records = checkins(on: date)
        guard !records.isEmpty else { return .clear }
        if records.contains(where: { !$0.isPositive }) { return .red.opacity(0.45) }
        if records.contains(where: \.isPositive) { return .green.opacity(0.45) }
        return .clear
    }

    private func hasReflection(on date: Date) -> Bool {
        guard let j = journal(for: date) else { return false }
        return !j.content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var monthTitle: String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy年M月"
        return formatter.string(from: month)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button(action: onPreviousMonth) {
                    Image(systemName: "chevron.left")
                        .font(.caption2.bold())
                }
                .buttonStyle(.plain)

                Spacer()

                Button {
                    jumpToDate = month
                    showJumpToDatePicker = true
                } label: {
                    HStack(spacing: 4) {
                        Text(monthTitle).font(.subheadline.bold())
                        Image(systemName: "calendar.badge.clock")
                            .font(.caption2.bold())
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                Button(action: onNextMonth) {
                    Image(systemName: "chevron.right")
                        .font(.caption2.bold())
                }
                .buttonStyle(.plain)
            }

            let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
            VStack(spacing: 6) {
                HStack {
                    ForEach(["日", "一", "二", "三", "四", "五", "六"], id: \.self) { day in
                        Text(day)
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }

                LazyVGrid(columns: columns, spacing: 6) {
                    ForEach(Array(monthDates.enumerated()), id: \.offset) { _, date in
                        if let date {
                            let isToday = calendar.isDateInToday(date)
                            let background = backgroundColor(for: date)
                            let textColor: Color = background == .clear ? .primary : .white
                            let reflect = hasReflection(on: date)

                            Button {
                                onDayTap(date)
                            } label: {
                                ZStack {
                                    if reflect {
                                        Circle()
                                            .stroke(Color.red, lineWidth: 2.2)
                                            .frame(width: 30, height: 30)
                                    }
                                    Text("\(calendar.component(.day, from: date))")
                                        .font(.caption2.bold())
                                        .foregroundStyle(textColor)
                                }
                                .frame(maxWidth: .infinity, minHeight: 34)
                                .background(background)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .strokeBorder(style: StrokeStyle(lineWidth: 1.2, dash: [4, 3]))
                                        .foregroundStyle(isToday ? Color.primary.opacity(0.45) : Color.clear)
                                )
                                .cornerRadius(10)
                            }
                            .buttonStyle(.plain)
                        } else {
                            Color.clear.frame(minHeight: 34)
                        }
                    }
                }
            }
        }
        .padding(12)
        .background(.thinMaterial)
        .cornerRadius(18)
        .padding(.horizontal)
    }
}
