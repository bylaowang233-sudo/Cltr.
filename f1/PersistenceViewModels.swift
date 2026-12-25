import Foundation
import Combine
import SwiftData

@MainActor
final class JournalStoreViewModel: ObservableObject {
    func saveJournal(context: ModelContext, modeRawValue: String, mood: String, urgeLevel: Int, content: String, date: Date = .now) {
        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        let record = JournalRecord(date: date, modeRawValue: modeRawValue, mood: mood, urgeLevel: urgeLevel, content: content)
        context.insert(record)
        try? context.save()
    }

    /// 保存当天感想：仅替换「同一天 + 同一模式」下的日记，不影响其它模式
    func saveReflection(context: ModelContext, mode: AddictionMode, content: String, date: Date) {
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        let calendar = Calendar.current
        let all = (try? context.fetch(FetchDescriptor<JournalRecord>())) ?? []
        for record in all where calendar.isDate(record.date, inSameDayAs: date) && record.belongsTo(mode: mode) {
            context.delete(record)
        }
        let record = JournalRecord(date: date, modeRawValue: mode.rawValue, mood: "📝", urgeLevel: 0, content: trimmed)
        context.insert(record)
        try? context.save()
    }
}

@MainActor
final class CheckinStoreViewModel: ObservableObject {
    func saveCheckin(context: ModelContext, modeRawValue: String, positive: Bool, date: Date = .now) {
        let record = CheckinRecord(date: date, modeRawValue: modeRawValue, isPositive: positive)
        context.insert(record)
        try? context.save()
    }
}

extension AppViewModel {
    func markCheckin(context: ModelContext, isPositive: Bool, date: Date = .now) {
        let mode = modeManager.currentMode
        let calendar = Calendar.current
        let dayStart = calendar.startOfDay(for: date)
        let nextDay = calendar.date(byAdding: .day, value: 1, to: dayStart) ?? date

        let descriptor = FetchDescriptor<CheckinRecord>(
            predicate: #Predicate<CheckinRecord> { record in
                record.date >= dayStart && record.date < nextDay
            }
        )
        let sameDay = (try? context.fetch(descriptor)) ?? []

        if isPositive {
            // 正向签到：当日该模式只保留一条正向记录（与「每日签到」一致）
            for record in sameDay where record.belongsTo(mode: mode) {
                context.delete(record)
            }
        } else {
            // 破戒：只移除当日正向记录，保留已有破戒记录并再追加一条，便于同日多次破戒在战绩/折线中累计（每次 −2）
            for record in sameDay where record.belongsTo(mode: mode) && record.isPositive {
                context.delete(record)
            }
        }

        let record = CheckinRecord(date: date, modeRawValue: mode.rawValue, isPositive: isPositive)
        context.insert(record)
        try? context.save()
    }

    func checkinRewards(for streak: Int) -> (xp: Int, coin: Int) {
        let multiplier = 1.0 + min(Double(max(streak - 1, 0)) * 0.08, 1.2)
        let xp = Int((20.0 * multiplier).rounded())
        let coin = Int((5.0 * multiplier).rounded())
        return (max(xp, 20), max(coin, 5))
    }

    func handlePositiveCheckin(context: ModelContext, date: Date = .now) {
        let mode = modeManager.currentMode
        guard canPositiveCheckinToday(context: context, mode: mode, date: date) else {
            if hasPositiveCheckinToday(context: context, mode: mode, date: date) {
                showToast("今天在「\(mode.config.title)」已签到过了")
            } else {
                showToast("今日已在「\(mode.config.title)」破戒，无法再签到，明日再试")
            }
            return
        }
        markDailyCheckin(today: date)
        markCheckin(context: context, isPositive: true, date: date)
        syncStreakDaysFromCheckins(context: context, mode: mode)
        let newStreak = streakDays
        let rewards = checkinRewards(for: max(newStreak, 1))
        totalCheckinsCount += 1
        addXP(rewards.xp)
        addCoins(rewards.coin)
        taskCount += 1
        showToast(checkinMessage(for: newStreak))
    }

    /// 当前模式在指定日是否已有「正向打卡」记录（与日历、圆环同源）。
    func hasPositiveCheckinToday(context: ModelContext, mode: AddictionMode? = nil, date: Date = .now) -> Bool {
        let m = mode ?? modeManager.currentMode
        let cal = Calendar.current
        let dayStart = cal.startOfDay(for: date)
        guard let nextDay = cal.date(byAdding: .day, value: 1, to: dayStart) else { return false }
        let desc = FetchDescriptor<CheckinRecord>(
            predicate: #Predicate<CheckinRecord> { r in
                r.date >= dayStart && r.date < nextDay
            }
        )
        let records = (try? context.fetch(desc)) ?? []
        return records.contains { $0.belongsTo(mode: m) && $0.isPositive }
    }

    /// 当日是否允许再记一笔正向签到（无当日正向记录，且本模式当日未点击破戒锁定）。
    func canPositiveCheckinToday(context: ModelContext, mode: AddictionMode? = nil, date: Date = .now) -> Bool {
        let m = mode ?? modeManager.currentMode
        if hasPositiveCheckinToday(context: context, mode: m, date: date) { return false }
        if isPositiveCheckinBlockedForToday(on: date) { return false }
        return true
    }

    /// 用 SwiftData 连续正向打卡重算当前模式的 `streakDays`，与首页圆环、日历一致。
    func syncStreakDaysFromCheckins(context: ModelContext, mode: AddictionMode? = nil) {
        let m = mode ?? modeManager.currentMode
        let all = (try? context.fetch(FetchDescriptor<CheckinRecord>())) ?? []
        let modeRecords = all.filter { $0.belongsTo(mode: m) }
        streakDays = CheckinStreakCalculator.consecutivePositiveStreak(records: modeRecords)
        objectWillChange.send()
        saveModeData()
    }
}
