//
//  NotificationScheduler.swift
//  NamazVakti
//
//  Requests notification permission and schedules local notifications for
//  upcoming prayer times according to the user's `NotificationPreferences`:
//  per-prayer toggles, optional sound, and an optional early reminder fired a
//  few minutes before each marker. Rescheduling clears the app's previously
//  scheduled requests so the pending set always reflects the freshest cache
//  and settings.
//

import Foundation
import UserNotifications

@MainActor
final class NotificationScheduler {
    private let center: UNUserNotificationCenter
    /// Cap on pending requests. iOS/macOS allow 64; we stay under.
    private let maxScheduled = 60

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

    /// Current system permission state, for display in Settings.
    func authorizationStatus() async -> UNAuthorizationStatus {
        guard !isPreview else { return .notDetermined }
        return await center.notificationSettings().authorizationStatus
    }

    /// Replaces all scheduled prayer notifications with ones derived from
    /// `days`, honouring the user's preferences.
    func reschedule(from days: [PrayerDay], preferences: NotificationPreferences) async {
        guard !isPreview else { return }

        center.removeAllPendingNotificationRequests()

        guard preferences.enabled, !preferences.enabledPrayers.isEmpty else { return }
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized
                || settings.authorizationStatus == .provisional else { return }

        let now = Date.now
        var pending: [(date: Date, request: UNNotificationRequest)] = []

        for day in days {
            for prayer in Prayer.allCases where preferences.enabledPrayers.contains(prayer) {
                guard let fireDate = day.time(for: prayer), fireDate > now else { continue }
                let rawTime = day.rawTime(for: prayer)

                pending.append((fireDate, makeRequest(
                    identifier: "\(day.dayID)-\(prayer.rawValue)",
                    title: prayer.displayName,
                    body: String(localized: "\(prayer.displayName) vakti girdi (\(rawTime)).", comment: "Notification body when a prayer time starts. First is the prayer name, second is the clock time."),
                    fireDate: fireDate,
                    withSound: preferences.soundEnabled
                )))

                if let minutes = preferences.reminderMinutes {
                    let reminderDate = fireDate.addingTimeInterval(TimeInterval(-minutes * 60))
                    guard reminderDate > now else { continue }
                    pending.append((reminderDate, makeRequest(
                        identifier: "\(day.dayID)-\(prayer.rawValue)-reminder",
                        title: String(localized: "\(prayer.displayName) yaklaşıyor", comment: "Early reminder notification title. The variable is the prayer name."),
                        body: String(localized: "\(prayer.displayName) vaktine \(minutes) dakika kaldı (\(rawTime)).", comment: "Early reminder notification body. Variables: prayer name, minutes remaining, clock time."),
                        fireDate: reminderDate,
                        withSound: preferences.soundEnabled
                    )))
                }
            }
        }

        // Nearest notifications first so the cap trims the far future, not
        // the next few days.
        for (_, request) in pending.sorted(by: { $0.date < $1.date }).prefix(maxScheduled) {
            try? await center.add(request)
        }
    }

    private func makeRequest(
        identifier: String,
        title: String,
        body: String,
        fireDate: Date,
        withSound: Bool
    ) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        if withSound {
            content.sound = .default
        }

        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute],
            from: fireDate
        )
        let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        return UNNotificationRequest(identifier: identifier, content: content, trigger: trigger)
    }
}
