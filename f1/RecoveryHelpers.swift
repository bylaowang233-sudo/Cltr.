import Foundation

extension AppViewModel {
    func recoverySummary(for category: String) -> String {
        switch category {
        case "brain":
            return "稳步修复"
        case "energy":
            return "逐步回升"
        case "focus":
            return "改善中"
        default:
            return "待同步"
        }
    }
}
