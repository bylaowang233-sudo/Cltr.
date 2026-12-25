import Foundation
import Combine
import SwiftUI
import SwiftData

struct ToastMessage: Identifiable, Equatable {
    let id = UUID()
    let text: String
}

struct FailureLogEntry: Identifiable, Codable, Equatable {
    let id: UUID
    let date: Date
    let reason: String
    let streakBeforeReset: Int
    let coinDelta: Int

    init(id: UUID = UUID(), date: Date = .now, reason: String, streakBeforeReset: Int, coinDelta: Int) {
        self.id = id
        self.date = date
        self.reason = reason
        self.streakBeforeReset = streakBeforeReset
        self.coinDelta = coinDelta
    }
}

@MainActor
final class HomeViewModel: ObservableObject {
    @Published var motivationIndex: Int = 0

    private func quoteList(for mode: AddictionMode) -> [String] {
        HomeDailyWisdom.quotes(for: mode)
    }

    func currentQuote(for mode: AddictionMode) -> String {
        let q = quoteList(for: mode)
        guard !q.isEmpty else { return "" }
        let i = min(max(0, motivationIndex), q.count - 1)
        return q[i]
    }

    func refreshQuote(mode: AddictionMode) {
        let q = quoteList(for: mode)
        guard q.count > 1 else { return }
        let availableIndices = q.indices.filter { $0 != motivationIndex }
        motivationIndex = availableIndices.randomElement() ?? motivationIndex
    }

    /// 切换模式时换一批与模式匹配的箴言。
    func pickRandomQuote(for mode: AddictionMode) {
        let q = quoteList(for: mode)
        guard !q.isEmpty else { return }
        motivationIndex = Int.random(in: q.indices)
    }

    /// 语录池长度变化或下标越界时修正。
    func ensureValidIndex(for mode: AddictionMode) {
        let q = quoteList(for: mode)
        guard !q.isEmpty else { return }
        if motivationIndex < 0 || motivationIndex >= q.count {
            motivationIndex = Int.random(in: q.indices)
        }
    }
}

@MainActor
final class ProgressViewModel: ObservableObject {
    let milestones: [MilestoneItem] = [
        .init(title: "3 天", humor: "先把手稳住", subtitle: "开始打断旧习惯回路", targetDays: 3),
        .init(title: "7 天", humor: "一周硬仗", subtitle: "冲动波峰开始没那么吓人", targetDays: 7),
        .init(title: "14 天", humor: "进入节奏", subtitle: "注意力和睡眠通常会更稳一点", targetDays: 14),
        .init(title: "30 天", humor: "月度里程碑", subtitle: "开始建立新的日常奖励机制", targetDays: 30),
        .init(title: "90 天", humor: "传说级别", subtitle: "长期模式基本成型，继续守住", targetDays: 90)
    ]
}

@MainActor
final class AppViewModel: ObservableObject {
    /// 每模式金币：从未写入 `coin` 键时视为该初始值；存储与展示下限为 0，无上限。
    static let defaultInitialCoin = 30

    let modeManager: ModeManager

    init(modeManager: ModeManager? = nil) {
        self.modeManager = modeManager ?? ModeManager()
    }
    var streakDays: Int {
        get { modeStore.int("streakDays") }
        set { modeStore.set(newValue, for: "streakDays") }
    }
    var xp: Int {
        get { modeStore.int("xp") }
        set { modeStore.set(newValue, for: "xp") }
    }
    var level: Int {
        get { max(modeStore.int("level"), 1) }
        set { modeStore.set(newValue, for: "level") }
    }
    var coin: Int {
        get {
            let store = modeStore
            guard store.hasValue(for: "coin") else { return AppViewModel.defaultInitialCoin }
            return max(0, store.int("coin"))
        }
        set {
            modeStore.set(max(0, newValue), for: "coin")
        }
    }
    var protectionCards: Int {
        get { modeStore.int("protectionCards") }
        set { modeStore.set(newValue, for: "protectionCards") }
    }
    var failureLogsJSON: String {
        get { modeStore.string("failureLogsJSON") }
        set { modeStore.set(newValue, for: "failureLogsJSON") }
    }
    var taskCount: Int {
        get { modeStore.int("taskCount") }
        set { modeStore.set(newValue, for: "taskCount") }
    }
    var relapseCount: Int {
        get { modeStore.int("relapseCount") }
        set { modeStore.set(newValue, for: "relapseCount") }
    }
    var totalCheckinsCount: Int {
        get { modeStore.int("totalCheckinsCount") }
        set { modeStore.set(newValue, for: "totalCheckinsCount") }
    }
    var totalRelapsesCount: Int {
        get { modeStore.int("totalRelapsesCount") }
        set { modeStore.set(newValue, for: "totalRelapsesCount") }
    }
    var isDarkTheme: Bool {
        get { modeStore.bool("isDarkTheme") }
        set {
            objectWillChange.send()
            modeStore.set(newValue, for: "isDarkTheme")
        }
    }
    var lastCheckinDate: String {
        get { modeStore.string("lastCheckinDate") }
        set { modeStore.set(newValue, for: "lastCheckinDate") }
    }
    /// 与当日自然日（yyyy-MM-dd）一致时：本模式当天已点击破戒，禁止当日正向签到；各模式独立存储。
    var positiveCheckinBlockedDay: String {
        get {
            let v = modeStore.string("positiveCheckinBlockedDay")
            if !v.isEmpty { return v }
            return modeStore.string("noSecondPositiveSignInDay")
        }
        set { modeStore.set(newValue, for: "positiveCheckinBlockedDay") }
    }
    var selectedMood: String {
        get { let value = modeStore.string("selectedMood"); return value.isEmpty ? "💪" : value }
        set { modeStore.set(newValue, for: "selectedMood") }
    }
    var savedUrgeLevel: Int {
        get { modeStore.int("savedUrgeLevel") }
        set { modeStore.set(newValue, for: "savedUrgeLevel") }
    }
    var savedJournalText: String {
        get { modeStore.string("savedJournalText") }
        set { modeStore.set(newValue, for: "savedJournalText") }
    }
    var userName: String {
        get { let value = modeStore.string("userName"); return value.isEmpty ? "修行者" : value }
        set { modeStore.set(newValue, for: "userName") }
    }
    var userAvatar: String {
        get { let value = modeStore.string("userAvatar"); return value.isEmpty ? "person.crop.circle" : value }
        set { modeStore.set(newValue, for: "userAvatar") }
    }
    var userAvatarIsCustom: Bool {
        get { modeStore.bool("userAvatarIsCustom") }
        set { modeStore.set(newValue, for: "userAvatarIsCustom") }
    }

    var battleAssessmentScore: Int {
        get { modeStore.int("battleAssessmentScore") }
        set { modeStore.set(newValue, for: "battleAssessmentScore") }
    }
    var battlePlanTargetDays: Int {
        get { modeStore.int("battlePlanTargetDays") }
        set { modeStore.set(newValue, for: "battlePlanTargetDays") }
    }
    var battlePlanBadge: String {
        get { modeStore.string("battlePlanBadge") }
        set { modeStore.set(newValue, for: "battlePlanBadge") }
    }
    var battlePlanSummary: String {
        get { modeStore.string("battlePlanSummary") }
        set { modeStore.set(newValue, for: "battlePlanSummary") }
    }
    var battlePlanActive: Bool {
        get { modeStore.bool("battlePlanActive") }
        set { modeStore.set(newValue, for: "battlePlanActive") }
    }

    /// 主页圆环目标天数：激活作战计划则用计划天数，否则默认 30
    var ringGoalDays: Int {
        if battlePlanActive && battlePlanTargetDays > 0 {
            return battlePlanTargetDays
        }
        return 30
    }

    func applyBattleAssessment(totalScore: Int) {
        let clamped = min(40, max(10, totalScore))
        let o = BattlePlanEngine.outcome(mode: modeManager.currentMode, score: clamped)
        battleAssessmentScore = clamped
        battlePlanTargetDays = o.targetDays
        battlePlanBadge = o.badge
        battlePlanSummary = o.summary
        battlePlanActive = false
        objectWillChange.send()
        saveModeData()
    }

    func clearBattleAssessment() {
        battleAssessmentScore = 0
        battlePlanTargetDays = 0
        battlePlanBadge = ""
        battlePlanSummary = ""
        battlePlanActive = false
        objectWillChange.send()
        saveModeData()
    }

    func activateBattlePlan() {
        guard battleAssessmentScore > 0, battlePlanTargetDays > 0 else { return }
        battlePlanActive = true
        objectWillChange.send()
        saveModeData()
    }

    @Published var selectedTab: AppTab = .home
    @Published var toast: ToastMessage?
    @Published var showReactionSheet = false
    @Published var showRecoveryQuiz = false
    @Published var currentRecoveryCategory: String?
    @Published var reactionMessage: String = ""
    @Published var reactionSubMessage: String = ""

    private var toastDismissWorkItem: DispatchWorkItem?

    private let isoFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.calendar = Calendar.current
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    func isPositiveCheckinBlockedForToday(on date: Date = .now) -> Bool {
        let key = positiveCheckinBlockedDay.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else { return false }
        return key == isoFormatter.string(from: date)
    }

    func xpThreshold(for level: Int) -> Int {
        max(120, Int(pow(Double(level), 1.6) * 120.0))
    }

    func addXP(_ amount: Int) {
        xp += amount
        while xp >= xpThreshold(for: level) {
            xp -= xpThreshold(for: level)
            level += 1
            showToast("🎉 升级！现在是 Lv.\(level)！")
        }
    }

    func addCoins(_ amount: Int) {
        guard amount != 0 else { return }
        coin += amount
    }

    func spendCoins(_ amount: Int) -> Bool {
        guard amount > 0 else { return false }
        guard coin >= amount else { return false }
        coin -= amount
        return true
    }

    var failureLogs: [FailureLogEntry] {
        get {
            guard let data = failureLogsJSON.data(using: .utf8),
                  let decoded = try? JSONDecoder().decode([FailureLogEntry].self, from: data) else { return [] }
            return decoded
        }
        set {
            let encoded = (try? JSONEncoder().encode(newValue)) ?? Data()
            failureLogsJSON = String(data: encoded, encoding: .utf8) ?? ""
        }
    }

    func purchaseProtectionCard(cost: Int = 80) -> Bool {
        guard cost > 0 else { return false }
        guard spendCoins(cost) else { return false }
        protectionCards += 1
        showToast("已购买保护卡 +1")
        return true
    }

    func consumeProtectionCard() -> Bool {
        guard protectionCards > 0 else { return false }
        protectionCards -= 1
        return true
    }

    func addFailureLog(reason: String, streakBeforeReset: Int, coinDelta: Int) {
        var logs = failureLogs
        logs.insert(FailureLogEntry(date: .now, reason: reason, streakBeforeReset: streakBeforeReset, coinDelta: coinDelta), at: 0)
        failureLogs = logs
    }

    func showToast(_ message: String) {
        toastDismissWorkItem?.cancel()
        toast = ToastMessage(text: message)
        let workItem = DispatchWorkItem { [weak self] in
            guard let self else { return }
            if self.toast?.text == message {
                self.toast = nil
            }
        }
        toastDismissWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2, execute: workItem)
    }

    func checkinMessage(for streak: Int) -> String {
        switch streak {
        case 0...3:
            return ["今天这波稳住了。", "可以，至少今天没掉。", "先把这一关守住。", "不错，开了个好头。"].randomElement()!
        case 4...7:
            return ["行啊兄弟，开始像样了。", "这节奏不错，别松。", "今天又扛过去了。", "连续天数继续往上走。"].randomElement()!
        case 8...14:
            return ["不错，这状态开始对了。", "今天这关过得挺漂亮。", "已经比之前稳很多了。", "这波有点东西。"].randomElement()!
        case 15...30:
            return ["你这节奏越来越像回事了。", "不是运气，是真在变稳。", "今天守住得很漂亮。", "持续性已经出来了。"].randomElement()!
        default:
            return ["西格玛味越来越浓了。", "这不是坚持，这是成型了。", "你这状态有点离谱，是真的稳。", "已经不是普通打卡，是修行。"].randomElement()!
        }
    }

    func relapseMessage(for count: Int) -> String {
        switch count {
        case 1:
            return ["又来了兄弟？", "今天也没躲过去。", "行，先记一笔。", "这次先算你一次。"].randomElement()!
        case 2:
            return ["好家伙，开始连招了。", "你这状态有点危险。", "别继续往下滑了。", "今天有点刹不住了。"].randomElement()!
        case 3:
            return ["神了，今天已经第三次了。", "这不是失误，这是连续剧。", "先停一下，别再往下滚了。", "已经开始失控了，先撤。"].randomElement()!
        default:
            return ["今天是和破戒杠上了？", "这不是失误，这是循环。", "兄弟，先停一下吧。", "再继续就很难收了。"].randomElement()!
        }
    }

    func markDailyCheckin(today: Date = .now) {
        lastCheckinDate = isoFormatter.string(from: today)
    }

    func startRecoveryQuiz(category: String) {
        currentRecoveryCategory = category
        showRecoveryQuiz = true
    }

    func handleFailure(context: ModelContext, date: Date = .now) {
        let previousStreak = streakDays
        let penalty = 15
        let protected = consumeProtectionCard()

        let mode = modeManager.currentMode

        if protected {
            addFailureLog(reason: "保护卡抵消破戒", streakBeforeReset: previousStreak, coinDelta: 0)
            markDailyCheckin(today: date)
            markCheckin(context: context, isPositive: false, date: date)
            showToast("🛡️ 保护卡生效，本次未清零")
        } else {
            coin -= penalty
            relapseCount += 1
            totalRelapsesCount += 1
            markDailyCheckin(today: date)
            markCheckin(context: context, isPositive: false, date: date)
            addFailureLog(reason: "破戒", streakBeforeReset: previousStreak, coinDelta: -penalty)
            showToast(relapseMessage(for: relapseCount))
        }

        positiveCheckinBlockedDay = isoFormatter.string(from: date)
        syncStreakDaysFromCheckins(context: context, mode: mode)
    }

    func resetAllDataState() {
        for mode in AddictionMode.allCases {
            Self.resetModeKeyValueStore(ModeKeyValueStore(prefix: mode.config.storagePrefix))
        }
        selectedTab = .home
        toast = nil
        showReactionSheet = false
        showRecoveryQuiz = false
        currentRecoveryCategory = nil
        reactionMessage = ""
        reactionSubMessage = ""
        PersonalityAlmanacStore.shared.clearAllQuizPersistence()
        objectWillChange.send()
    }

    /// 将某一模式的本地存档恢复为初始值（清除全部数据时对三种模式各执行一次）。
    private static func resetModeKeyValueStore(_ store: ModeKeyValueStore) {
        store.set(0, for: "streakDays")
        store.set(0, for: "xp")
        store.set(1, for: "level")
        store.set(AppViewModel.defaultInitialCoin, for: "coin")
        store.set(0, for: "protectionCards")
        store.set("", for: "failureLogsJSON")
        store.set(0, for: "taskCount")
        store.set(0, for: "relapseCount")
        store.set(0, for: "totalCheckinsCount")
        store.set(0, for: "totalRelapsesCount")
        store.set(true, for: "isDarkTheme")
        store.set("", for: "lastCheckinDate")
        store.set("💪", for: "selectedMood")
        store.set(0, for: "savedUrgeLevel")
        store.set("", for: "savedJournalText")
        store.set("修行者", for: "userName")
        store.set("person.crop.circle", for: "userAvatar")
        store.set(false, for: "userAvatarIsCustom")
        store.set(0, for: "battleAssessmentScore")
        store.set(0, for: "battlePlanTargetDays")
        store.set("", for: "battlePlanBadge")
        store.set("", for: "battlePlanSummary")
        store.set(false, for: "battlePlanActive")
        store.set("", for: "positiveCheckinBlockedDay")
        store.set("", for: "noSecondPositiveSignInDay")
    }
}
