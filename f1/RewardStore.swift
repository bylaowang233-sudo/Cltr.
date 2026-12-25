import Foundation
import SwiftUI
import Combine

@MainActor
final class RewardStore: ObservableObject {
    static let shared = RewardStore()

    @AppStorage("coins") var coins: Int = 30
    @AppStorage("hasProtectionCard") var hasProtectionCard: Bool = false
    @AppStorage("protectionCardCount") var protectionCardCount: Int = 0
    @AppStorage("failureLogs") private var failureLogsData: Data = Data()

    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    var failureLogs: [FailureLog] {
        get {
            (try? decoder.decode([FailureLog].self, from: failureLogsData)) ?? []
        }
        set {
            failureLogsData = (try? encoder.encode(newValue)) ?? Data()
        }
    }

    func addFailureLog(_ log: FailureLog) {
        var logs = failureLogs
        logs.insert(log, at: 0)
        failureLogs = Array(logs.prefix(100))
    }

    func canBuyProtectionCard(cost: Int) -> Bool {
        coins >= cost
    }

    func buyProtectionCard(cost: Int) -> Bool {
        guard coins >= cost else { return false }
        coins -= cost
        protectionCardCount += 1
        hasProtectionCard = true
        return true
    }

    func consumeProtectionCard() -> Bool {
        guard protectionCardCount > 0 else { return false }
        protectionCardCount -= 1
        hasProtectionCard = protectionCardCount > 0
        return true
    }
}
