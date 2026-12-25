import Combine
import Foundation
import SwiftUI

enum AddictionMode: String, CaseIterable, Codable {
    case nofap
    case smoking
    case alcohol

    var config: ModeConfig {
        switch self {
        case .nofap:
            return ModeConfig(
                title: "戒色",
                icon: "flame.fill",
                startButtonText: "开始戒色",
                relapseText: "破戒",
                storagePrefix: "nofap",
                themeColor: Color(red: 0.48, green: 0.50, blue: 0.54),
                yuanAssistantURL: URL(string: "https://jv2dqtk5vy.coze.site/")!
            )
        case .smoking:
            return ModeConfig(
                title: "戒烟",
                icon: "smoke.fill",
                startButtonText: "开始戒烟",
                relapseText: "复吸",
                storagePrefix: "smoking",
                themeColor: Color(red: 0.12, green: 0.68, blue: 0.58),
                yuanAssistantURL: URL(string: "https://tfdpqmvs4q.coze.site/")!
            )
        case .alcohol:
            return ModeConfig(
                title: "戒酒",
                icon: "wineglass.fill",
                startButtonText: "开始戒酒",
                relapseText: "复饮",
                storagePrefix: "alcohol",
                themeColor: Color(red: 0.92, green: 0.52, blue: 0.68),
                yuanAssistantURL: URL(string: "https://znxd6r2r45.coze.site/")!
            )
        }
    }

    /// 戒色 + 深色模式下的全屏底色（暗蓝）
    static var nofapDarkModeBackground: Color {
        Color(red: 0.04, green: 0.07, blue: 0.18)
    }

    /// 戒烟 + 深色模式下的全屏底色（#403030，偏暖的深褐灰）
    static var smokingDarkModeBackground: Color {
        Color(red: 64 / 255, green: 48 / 255, blue: 48 / 255)
    }

    /// 深色主题下用于根层 `ZStack` 的自定义底色；`nil` 时使用系统默认。
    func customDarkModeRootBackground() -> Color? {
        switch self {
        case .nofap: return Self.nofapDarkModeBackground
        case .smoking: return Self.smokingDarkModeBackground
        case .alcohol: return nil
        }
    }

    /// 浅色主题下根层底色；戒色模式为浅灰，其它模式跟随系统。
    func customLightModeRootBackground() -> Color? {
        switch self {
        case .nofap:
            return Color(red: 0.93, green: 0.93, blue: 0.95)
        case .smoking, .alcohol:
            return nil
        }
    }

    /// 根层底色（随深浅色与模式切换）
    func rootChromeBackground(isDarkTheme: Bool) -> Color? {
        if isDarkTheme {
            return customDarkModeRootBackground()
        }
        return customLightModeRootBackground()
    }

    /// 工具/杂志页顶部标题（与日记、全屏 YUAN 助手导航标题无关）
    var magazineScreenTitle: String {
        switch self {
        case .nofap: return "戒色"
        case .smoking: return "戒烟"
        case .alcohol: return "戒酒"
        }
    }

    func uiAccentColor(isDark: Bool) -> Color {
        switch self {
        case .nofap:
            if isDark {
                return Color(red: 0.48, green: 0.74, blue: 0.98)
            }
            return Color(red: 0.34, green: 0.40, blue: 0.52)
        case .smoking:
            if isDark {
                return Color(red: 0.52, green: 0.38, blue: 0.26)
            }
            return Color(red: 0.12, green: 0.68, blue: 0.58)
        case .alcohol:
            if isDark {
                return Color(red: 0.36, green: 0.18, blue: 0.52)
            }
            return Color(red: 0.95, green: 0.58, blue: 0.72)
        }
    }

    /// 测评/说明类楷书正文色：随模式与深浅色调整，便于长文阅读
    func uiKaiBodyTextColor(isDark: Bool) -> Color {
        switch self {
        case .nofap:
            return isDark ? Color(red: 0.90, green: 0.93, blue: 0.99) : Color(red: 0.11, green: 0.11, blue: 0.13)
        case .smoking:
            return isDark ? Color(red: 0.90, green: 0.87, blue: 0.82) : Color(red: 0.10, green: 0.36, blue: 0.32)
        case .alcohol:
            return isDark ? Color(red: 0.95, green: 0.88, blue: 0.91) : Color(red: 0.42, green: 0.22, blue: 0.32)
        }
    }

    /// 测评辅助说明色（次于正文）
    func uiKaiMutedTextColor(isDark: Bool) -> Color {
        switch self {
        case .nofap:
            return isDark ? Color(red: 0.58, green: 0.68, blue: 0.86) : Color(red: 0.42, green: 0.44, blue: 0.48)
        case .smoking:
            return isDark ? Color(red: 0.68, green: 0.62, blue: 0.54) : Color(red: 0.32, green: 0.40, blue: 0.38)
        case .alcohol:
            return isDark ? Color(red: 0.72, green: 0.58, blue: 0.68) : Color(red: 0.52, green: 0.36, blue: 0.44)
        }
    }
}

struct ModeAccentColorKey: EnvironmentKey {
    static let defaultValue: Color = .cyan
}

extension EnvironmentValues {
    var modeAccentColor: Color {
        get { self[ModeAccentColorKey.self] }
        set { self[ModeAccentColorKey.self] = newValue }
    }
}

struct ModeConfig: Equatable {
    let title: String
    let icon: String
    let startButtonText: String
    let relapseText: String
    let storagePrefix: String
    let themeColor: Color
    /// 首页右上角 YUAN 助手（扣子发布页），按戒断模式区分
    let yuanAssistantURL: URL
}

@MainActor
final class ModeManager: ObservableObject {
    @Published var currentMode: AddictionMode {
        didSet { UserDefaults.standard.set(currentMode.rawValue, forKey: Self.currentModeKey) }
    }

    static let currentModeKey = "currentAddictionMode"

    init() {
        if let raw = UserDefaults.standard.string(forKey: Self.currentModeKey), let mode = AddictionMode(rawValue: raw) {
            self.currentMode = mode
        } else {
            self.currentMode = .nofap
        }
    }

    func switchMode(_ mode: AddictionMode) {
        currentMode = mode
    }
}

struct ModeKeyValueStore {
    let prefix: String
    private let defaults = UserDefaults.standard

    func key(_ name: String) -> String { "\(prefix)_\(name)" }

    func int(_ name: String) -> Int { defaults.object(forKey: key(name)) as? Int ?? 0 }
    func set(_ value: Int, for name: String) { defaults.set(value, forKey: key(name)) }

    /// 是否已为该键写入过值（与「读出来是 0」区分）。
    func hasValue(for name: String) -> Bool {
        defaults.object(forKey: key(name)) != nil
    }

    func bool(_ name: String) -> Bool {
        guard defaults.object(forKey: key(name)) != nil else { return false }
        return defaults.bool(forKey: key(name))
    }
    func set(_ value: Bool, for name: String) { defaults.set(value, forKey: key(name)) }

    func string(_ name: String) -> String { defaults.string(forKey: key(name)) ?? "" }
    func set(_ value: String, for name: String) { defaults.set(value, forKey: key(name)) }

    func date(_ name: String) -> Date? {
        defaults.object(forKey: key(name)) as? Date
    }

    func set(_ value: Date?, for name: String) {
        defaults.set(value, forKey: key(name))
    }

    func remove(_ name: String) {
        defaults.removeObject(forKey: key(name))
    }
}

extension AppViewModel {
    var mode: AddictionMode { modeManager.currentMode }
    var modeConfig: ModeConfig { modeManager.currentMode.config }
    /// 当前模式 + 当前深浅色下的界面强调色
    var modeAccentColor: Color { modeManager.currentMode.uiAccentColor(isDark: isDarkTheme) }
    var modeKaiBodyTextColor: Color { modeManager.currentMode.uiKaiBodyTextColor(isDark: isDarkTheme) }
    var modeKaiMutedTextColor: Color { modeManager.currentMode.uiKaiMutedTextColor(isDark: isDarkTheme) }
    var modeStore: ModeKeyValueStore { ModeKeyValueStore(prefix: modeConfig.storagePrefix) }

    private func migrateLegacyDataIfNeeded() {
        let defaults = UserDefaults.standard
        guard defaults.object(forKey: ModeManager.currentModeKey) == nil else { return }
        let nofapStore = ModeKeyValueStore(prefix: AddictionMode.nofap.config.storagePrefix)
        if defaults.object(forKey: "streakDays") != nil || defaults.object(forKey: "xp") != nil {
            nofapStore.set(defaults.integer(forKey: "streakDays"), for: "streakDays")
            nofapStore.set(defaults.integer(forKey: "xp"), for: "xp")
            nofapStore.set(max(defaults.integer(forKey: "level"), 1), for: "level")
            nofapStore.set(defaults.object(forKey: "coin") != nil ? defaults.integer(forKey: "coin") : 30, for: "coin")
            nofapStore.set(defaults.integer(forKey: "protectionCards"), for: "protectionCards")
            nofapStore.set(defaults.integer(forKey: "taskCount"), for: "taskCount")
            nofapStore.set(defaults.integer(forKey: "relapseCount"), for: "relapseCount")
            nofapStore.set(defaults.integer(forKey: "totalCheckinsCount"), for: "totalCheckinsCount")
            nofapStore.set(defaults.integer(forKey: "totalRelapsesCount"), for: "totalRelapsesCount")
            nofapStore.set(defaults.bool(forKey: "isDarkTheme"), for: "isDarkTheme")
            nofapStore.set(defaults.string(forKey: "lastCheckinDate") ?? "", for: "lastCheckinDate")
            nofapStore.set(defaults.string(forKey: "selectedMood") ?? "💪", for: "selectedMood")
            nofapStore.set(defaults.integer(forKey: "savedUrgeLevel"), for: "savedUrgeLevel")
            nofapStore.set(defaults.string(forKey: "savedJournalText") ?? "", for: "savedJournalText")
            nofapStore.set(defaults.string(forKey: "userName") ?? "修行者", for: "userName")
            nofapStore.set(defaults.string(forKey: "userAvatar") ?? "person.crop.circle", for: "userAvatar")
            nofapStore.set(defaults.bool(forKey: "userAvatarIsCustom"), for: "userAvatarIsCustom")
            defaults.set(AddictionMode.nofap.rawValue, forKey: ModeManager.currentModeKey)
        }
    }

    private func loadValue<T>(_ key: String, default defaultValue: T) -> T {
        let store = modeStore
        switch defaultValue {
        case is Int:
            return store.int(key) as? T ?? defaultValue
        case is Bool:
            return store.bool(key) as? T ?? defaultValue
        case let value as String:
            let storedValue = store.string(key)
            return (storedValue.isEmpty ? value : storedValue) as? T ?? defaultValue
        default:
            return defaultValue
        }
    }

    private func saveValue(_ key: String, _ value: Any) {
        let store = modeStore
        switch value {
        case let value as Int: store.set(value, for: key)
        case let value as Bool: store.set(value, for: key)
        case let value as String: store.set(value, for: key)
        default: break
        }
    }

    func loadModeDataIfNeeded() {
        migrateLegacyDataIfNeeded()
        _ = modeStore
        showReactionSheet = false
        showRecoveryQuiz = false
        currentRecoveryCategory = nil
        reactionMessage = ""
        reactionSubMessage = ""
    }

    func saveModeData() {
        let store = modeStore
        store.set(streakDays, for: "streakDays")
        store.set(xp, for: "xp")
        store.set(level, for: "level")
        store.set(coin, for: "coin")
        store.set(protectionCards, for: "protectionCards")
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
