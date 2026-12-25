import Foundation

/// 持久化 JSTI / JYTI / JJTI 图鉴解锁与最近一次测评总分（用于再次打开时直接展示结果）。
enum PersonalityQuizKind: String, CaseIterable {
    case jsti
    case jyti
    case jjti
}

final class PersonalityAlmanacStore {
    static let shared = PersonalityAlmanacStore()

    private let defaults = UserDefaults.standard

    private func key(for kind: PersonalityQuizKind) -> String {
        "personalityAlmanac.unlocked.\(kind.rawValue)"
    }

    private func lastScoreKey(for kind: PersonalityQuizKind) -> String {
        "personalityQuiz.lastScore.\(kind.rawValue)"
    }

    func unlockedTitles(for kind: PersonalityQuizKind) -> Set<String> {
        Set(defaults.stringArray(forKey: key(for: kind)) ?? [])
    }

    func recordUnlocked(title: String, kind: PersonalityQuizKind) {
        var set = unlockedTitles(for: kind)
        set.insert(title)
        defaults.set(Array(set).sorted(), forKey: key(for: kind))
    }

    /// 最近一次完成测评时的选项总分；`nil` 表示从未完成或已点「重新测试」清除。
    func lastScore(for kind: PersonalityQuizKind) -> Int? {
        defaults.object(forKey: lastScoreKey(for: kind)) as? Int
    }

    func saveLastScore(_ score: Int, kind: PersonalityQuizKind) {
        defaults.set(score, forKey: lastScoreKey(for: kind))
    }

    func clearLastScore(for kind: PersonalityQuizKind) {
        defaults.removeObject(forKey: lastScoreKey(for: kind))
    }

    /// 清除全部测评结果与图鉴解锁（如「清除所有数据」时调用）。
    func clearAllQuizPersistence() {
        for kind in PersonalityQuizKind.allCases {
            defaults.removeObject(forKey: key(for: kind))
            clearLastScore(for: kind)
        }
    }
}
