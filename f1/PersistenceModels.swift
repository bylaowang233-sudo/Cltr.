import Foundation
import SwiftData

@Model
final class JournalRecord {
    var date: Date
    var modeRawValue: String?
    var mood: String
    var urgeLevel: Int
    var content: String

    init(date: Date = .now, modeRawValue: String? = AddictionMode.nofap.rawValue, mood: String, urgeLevel: Int, content: String) {
        self.date = date
        self.modeRawValue = modeRawValue
        self.mood = mood
        self.urgeLevel = urgeLevel
        self.content = content
    }

    /// 是否与某戒断模式对应（`nil` 视为历史「戒色」数据）
    func belongsTo(mode: AddictionMode) -> Bool {
        (modeRawValue ?? AddictionMode.nofap.rawValue) == mode.rawValue
    }
}

@Model
final class CheckinRecord {
    var date: Date
    var modeRawValue: String?
    var isPositive: Bool

    init(date: Date = .now, modeRawValue: String? = AddictionMode.nofap.rawValue, isPositive: Bool) {
        self.date = date
        self.modeRawValue = modeRawValue
        self.isPositive = isPositive
    }

    /// 是否与某戒断模式对应（`nil` 视为历史「戒色」数据）
    func belongsTo(mode: AddictionMode) -> Bool {
        (modeRawValue ?? AddictionMode.nofap.rawValue) == mode.rawValue
    }
}

/// 从打卡记录计算「连续正向打卡」天数（与首页圆环逻辑一致，供多界面复用）
enum CheckinStreakCalculator {
    static func consecutivePositiveStreak(records: [CheckinRecord]) -> Int {
        let calendar = Calendar.current
        let sorted = records.sorted { $0.date > $1.date }
        guard let latest = sorted.first else { return 0 }
        guard latest.isPositive else { return 0 }

        var streak = 0
        var expectedDate = calendar.startOfDay(for: latest.date)

        for record in sorted {
            let recordDate = calendar.startOfDay(for: record.date)
            if calendar.isDate(recordDate, inSameDayAs: expectedDate) && record.isPositive {
                streak += 1
                guard let previousDay = calendar.date(byAdding: .day, value: -1, to: expectedDate) else { break }
                expectedDate = previousDay
            } else if recordDate < expectedDate {
                break
            } else if !record.isPositive {
                break
            }
        }

        return streak
    }
}
