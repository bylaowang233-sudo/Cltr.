import Foundation

struct FailureLog: Codable, Identifiable, Equatable {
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
