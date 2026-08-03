//
//  NotificationScheduler.swift
//  NamazVakti
//
//  Requests notification permission and schedules a local notification for each
//  upcoming prayer time. Sunrise (`gunes`) is skipped. Rescheduling clears the
//  app's previously scheduled requests so the pending set always reflects the
//  freshest cache.
//

import Foundation
import UserNotifications

@MainActor
final class NotificationScheduler {
    private let center: UNUserNotificationCenter
    /// Cap on pending requests. iOS/macOS allow 64; we stay well under.
    private let maxScheduled = 40

    /// Notification APIs are unavailable in the Xcode preview process and can
    /// crash it, so all entry points bail out there.
    private let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"

    init(center: UNUserNotificationCenter = .current()) {
        self.center = center
    }

    /// Asks for permission once. Safe to call on every launch.
    func requestAuthorization() async {
        guard !isPreview else { return }
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    /// Replaces all scheduled prayer notifications with ones derived from `days`.
    func reschedule(from days: [PrayerDay]) async {
        guard !isPreview else { return }
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional else { return }

        center.removeAllPendingNotificationRequests()

        let now = Date.now
        var scheduled = 0

        for day in days {
            for prayer in Prayer.allCases where prayer.triggersNotification {
                guard scheduled < maxScheduled else { return }
                guard let fireDate = day.time(for: prayer), fireDate > now else { continue }

                let content = UNMutableNotificationContent()
                content.title = prayer.displayName
                content.body = "\(prayer.displayName) vakti girdi (\(day.rawTime(for: prayer)))."
                content.sound = .default

                let components = Calendar.current.dateComponents(
                    [.year, .month, .day, .hour, .minute],
                    from: fireDate
                )
                let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
                let request = UNNotificationRequest(
                    identifier: "\(day.dayID)-\(prayer.rawValue)",
                    content: content,
                    trigger: trigger
                )
                try? await center.add(request)
                scheduled += 1
            }
        }
    }
}
