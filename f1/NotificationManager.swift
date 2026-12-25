import Foundation
import UserNotifications
import SwiftUI
import Combine

@MainActor
final class NotificationManager: ObservableObject {
    static let shared = NotificationManager()

    @AppStorage("dangerReminderEnabled") var dangerReminderEnabled: Bool = false
    @AppStorage("dangerReminderHour") var dangerReminderHour: Int = 22
    @AppStorage("dangerReminderMinute") var dangerReminderMinute: Int = 0

    private init() {}

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound]) { _, _ in }
    }

    func scheduleDangerReminder() {
        guard dangerReminderEnabled else {
            cancelDangerReminder()
            return
        }

        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [Self.reminderID])

        var dateComponents = DateComponents()
        dateComponents.hour = dangerReminderHour
        dateComponents.minute = dangerReminderMinute

        let content = UNMutableNotificationContent()
        content.title = "危险时段提醒"
        content.body = "现在是高危时段，请保持专注，远离触发源。"
        content.sound = .default

        let trigger = UNCalendarNotificationTrigger(dateMatching: dateComponents, repeats: true)
        let request = UNNotificationRequest(identifier: Self.reminderID, content: content, trigger: trigger)
        center.add(request)
    }

    func cancelDangerReminder() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [Self.reminderID])
    }

    private static let reminderID = "danger.reminder"
}
