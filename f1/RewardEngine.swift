import Foundation

struct CheckinRewardResult {
    let xpGained: Int
    let coinsGained: Int
    let streakAfter: Int
}

struct RelapseResult {
    let streakBeforeReset: Int
    let streakAfter: Int
    let coinDelta: Int
    let protectionUsed: Bool
}

struct RewardEngine {
    let baseXP: Int = 20
    let baseCoins: Int = 12
    let relapsePenalty: Int = 15
    let protectionCardCost: Int = 80

    func streakMultiplier(for streak: Int) -> Double {
        switch streak {
        case 0..<3: return 1.0
        case 3..<7: return 1.15
        case 7..<14: return 1.3
        case 14..<30: return 1.5
        case 30..<60: return 1.75
        default: return 2.0
        }
    }

    func xpRequired(for level: Int) -> Int {
        let base = 100.0
        let growth = pow(Double(level), 1.55)
        return Int(base * growth)
    }

    func checkinReward(for streak: Int) -> CheckinRewardResult {
        let multiplier = streakMultiplier(for: streak)
        let xp = Int((Double(baseXP) * multiplier).rounded())
        let coins = Int((Double(baseCoins) * multiplier).rounded())
        return CheckinRewardResult(xpGained: xp, coinsGained: coins, streakAfter: streak)
    }

    func relapsePenaltyAmount(usingProtection: Bool) -> Int {
        usingProtection ? 0 : relapsePenalty
    }
}
