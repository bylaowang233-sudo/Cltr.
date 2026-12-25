import Foundation
import SwiftData

extension ModeManager {
    private var defaults: UserDefaults { .standard }

    func hasLegacyNofapData() -> Bool {
        defaults.object(forKey: "streakDays") != nil ||
        defaults.object(forKey: "xp") != nil ||
        defaults.object(forKey: "level") != nil ||
        defaults.object(forKey: "coin") != nil ||
        defaults.object(forKey: "protectionCards") != nil
    }

    func migrateLegacyNofapIfNeeded() {
        guard currentMode == .nofap else { return }
        let prefix = currentMode.config.storagePrefix
        let prefixedStreak = defaults.object(forKey: "\(prefix)_streakDays") != nil
        guard !prefixedStreak else { return }

        let mappings: [(legacy: String, new: String)] = [
            ("streakDays", "streakDays"),
            ("xp", "xp"),
            ("level", "level"),
            ("coin", "coin"),
            ("protectionCards", "protectionCards"),
            ("failureLogsJSON", "failureLogsJSON"),
            ("taskCount", "taskCount"),
            ("relapseCount", "relapseCount"),
            ("totalCheckinsCount", "totalCheckinsCount"),
            ("totalRelapsesCount", "totalRelapsesCount"),
            ("isDarkTheme", "isDarkTheme"),
            ("lastCheckinDate", "lastCheckinDate"),
            ("selectedMood", "selectedMood"),
            ("savedUrgeLevel", "savedUrgeLevel"),
            ("savedJournalText", "savedJournalText"),
            ("userName", "userName"),
            ("userAvatar", "userAvatar"),
            ("userAvatarIsCustom", "userAvatarIsCustom"),
            ("battleAssessmentScore", "battleAssessmentScore"),
            ("battlePlanTargetDays", "battlePlanTargetDays"),
            ("battlePlanBadge", "battlePlanBadge"),
            ("battlePlanSummary", "battlePlanSummary"),
            ("battlePlanActive", "battlePlanActive"),
            ("positiveCheckinBlockedDay", "positiveCheckinBlockedDay")
        ]

        for mapping in mappings {
            let legacyValue = defaults.object(forKey: mapping.legacy)
            let newKey = "\(prefix)_\(mapping.new)"
            if let legacyValue {
                defaults.set(legacyValue, forKey: newKey)
            }
        }
    }
}

extension AppViewModel {
    func modeValueStore(for mode: AddictionMode? = nil) -> ModeKeyValueStore {
        ModeKeyValueStore(prefix: (mode ?? currentMode).config.storagePrefix)
    }

    var currentMode: AddictionMode {
        modeManager.currentMode
    }

    func refreshModeStorageFromManager() {
        syncModeDataIfNeeded()
    }

    func syncModeDataIfNeeded() {
        let store = modeValueStore()
        if store.int("streakDays") == 0 && streakDays != 0 {
            store.set(streakDays, for: "streakDays")
            store.set(xp, for: "xp")
            store.set(level, for: "level")
            store.set(coin, for: "coin")
            store.set(protectionCards, for: "protectionCards")
            store.set(failureLogsJSON, for: "failureLogsJSON")
            store.set(taskCount, for: "taskCount")
            store.set(relapseCount, for: "relapseCount")
            store.set(totalCheckinsCount, for: "totalCheckinsCount")
            store.set(totalRelapsesCount, for: "totalRelapsesCount")
            store.set(isDarkTheme, for: "isDarkTheme")
            store.set(lastCheckinDate, for: "lastCheckinDate")
            store.set(selectedMood, for: "selectedMood")
            store.set(savedUrgeLevel, for: "savedUrgeLevel")
            store.set(savedJournalText, for: "savedJournalText")
            store.set(userName, for: "userName")
            store.set(userAvatar, for: "userAvatar")
            store.set(userAvatarIsCustom, for: "userAvatarIsCustom")
            store.set(battleAssessmentScore, for: "battleAssessmentScore")
            store.set(battlePlanTargetDays, for: "battlePlanTargetDays")
            store.set(battlePlanBadge, for: "battlePlanBadge")
            store.set(battlePlanSummary, for: "battlePlanSummary")
            store.set(battlePlanActive, for: "battlePlanActive")
            store.set(positiveCheckinBlockedDay, for: "positiveCheckinBlockedDay")
        }
    }
}
