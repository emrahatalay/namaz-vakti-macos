//
//  SettingsStore.swift
//  NamazVakti
//
//  Persists user preferences (notification toggles per prayer, sound, early
//  reminder) in UserDefaults. The scheduler consumes a `NotificationPreferences`
//  snapshot so it never depends on the store directly.
//

import Foundation
import ServiceManagement

/// Immutable snapshot of everything the notification scheduler needs.
struct NotificationPreferences: Equatable {
    /// Master switch; when off nothing is scheduled.
    var enabled: Bool
    /// Markers the user wants to be notified about.
    var enabledPrayers: Set<Prayer>
    /// Whether scheduled notifications play a sound.
    var soundEnabled: Bool
    /// Minutes before each marker to fire an early reminder; nil when off.
    var reminderMinutes: Int?
}

/// When, relative to a prayer's entry time, the prayer lock engages.
enum LockTiming: String, CaseIterable, Identifiable {
    case before
    case atTime
    case after

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .before: return String(localized: "Vakitten önce", comment: "Lock timing option: before the prayer time")
        case .atTime: return String(localized: "Vakit girdiğinde", comment: "Lock timing option: when the prayer time starts")
        case .after: return String(localized: "Vakitten sonra", comment: "Lock timing option: after the prayer time")
        }
    }
}

@Observable
@MainActor
final class SettingsStore {
    private let defaults: UserDefaults

    private enum Key {
        static let notificationsEnabled = "settings.notificationsEnabled"
        static let enabledPrayers = "settings.enabledPrayers"
        static let soundEnabled = "settings.soundEnabled"
        static let reminderEnabled = "settings.reminderEnabled"
        static let reminderMinutes = "settings.reminderMinutes"
        static let menuBarBlinkEnabled = "settings.menuBarBlinkEnabled"
        static let madhhab = "settings.madhhab"
        static let lockEnabled = "settings.lock.enabled"
        static let lockPrayers = "settings.lock.prayers"
        static let lockTiming = "settings.lock.timing"
        static let lockOffsetMinutes = "settings.lock.offsetMinutes"
        static let lockDurationMinutes = "settings.lock.durationMinutes"
    }

    /// Master switch for all prayer notifications.
    var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: Key.notificationsEnabled) }
    }

    /// Prayers the user wants notifications for. Defaults to every marker
    /// except sunrise, which is informational.
    var enabledPrayers: Set<Prayer> {
        didSet { defaults.set(enabledPrayers.map(\.rawValue).sorted(), forKey: Key.enabledPrayers) }
    }

    /// Whether notifications play the default sound.
    var soundEnabled: Bool {
        didSet { defaults.set(soundEnabled, forKey: Key.soundEnabled) }
    }

    /// Whether an early "time approaching" reminder is scheduled.
    var reminderEnabled: Bool {
        didSet { defaults.set(reminderEnabled, forKey: Key.reminderEnabled) }
    }

    /// How many minutes before the marker the early reminder fires.
    var reminderMinutes: Int {
        didSet { defaults.set(reminderMinutes, forKey: Key.reminderMinutes) }
    }

    /// Whether the menu bar icon pulses when a prayer's time is running out.
    var menuBarBlinkEnabled: Bool {
        didSet { defaults.set(menuBarBlinkEnabled, forKey: Key.menuBarBlinkEnabled) }
    }

    /// School of law that decides which rak'at counts the lock screen shows.
    var madhhab: Madhhab {
        didSet { defaults.set(madhhab.rawValue, forKey: Key.madhhab) }
    }

    // MARK: Prayer lock

    /// Whether the computer locks itself around prayer times.
    var lockEnabled: Bool {
        didSet { defaults.set(lockEnabled, forKey: Key.lockEnabled) }
    }

    /// Prayers that trigger the lock. Sunrise is not a prayer, so it starts off.
    var lockPrayers: Set<Prayer> {
        didSet { defaults.set(lockPrayers.map(\.rawValue).sorted(), forKey: Key.lockPrayers) }
    }

    /// Whether the lock engages before, at, or after the prayer time.
    var lockTiming: LockTiming {
        didSet { defaults.set(lockTiming.rawValue, forKey: Key.lockTiming) }
    }

    /// Minutes before/after the prayer time (ignored for `.atTime`).
    var lockOffsetMinutes: Int {
        didSet { defaults.set(lockOffsetMinutes, forKey: Key.lockOffsetMinutes) }
    }

    /// How long the screen stays locked.
    var lockDurationMinutes: Int {
        didSet { defaults.set(lockDurationMinutes, forKey: Key.lockDurationMinutes) }
    }

    /// Signed seconds from the prayer time to the moment the lock engages.
    var lockOffsetSeconds: TimeInterval {
        switch lockTiming {
        case .before: return -TimeInterval(lockOffsetMinutes * 60)
        case .atTime: return 0
        case .after: return TimeInterval(lockOffsetMinutes * 60)
        }
    }

    /// Whether the app registers itself as a login item. The system is the
    /// source of truth (the user can also change it in System Settings), so
    /// this mirrors `SMAppService` instead of UserDefaults.
    var launchAtLoginEnabled: Bool {
        didSet {
            guard launchAtLoginEnabled != oldValue else { return }
            do {
                if launchAtLoginEnabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                // Registration failed; revert so the UI shows the real state.
                launchAtLoginEnabled = SMAppService.mainApp.status == .enabled
            }
        }
    }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        notificationsEnabled = defaults.object(forKey: Key.notificationsEnabled) as? Bool ?? true
        if let raw = defaults.stringArray(forKey: Key.enabledPrayers) {
            enabledPrayers = Set(raw.compactMap(Prayer.init(rawValue:)))
        } else {
            enabledPrayers = Set(Prayer.allCases.filter(\.notifiesByDefault))
        }
        soundEnabled = defaults.object(forKey: Key.soundEnabled) as? Bool ?? true
        reminderEnabled = defaults.object(forKey: Key.reminderEnabled) as? Bool ?? false
        reminderMinutes = defaults.object(forKey: Key.reminderMinutes) as? Int ?? 15
        menuBarBlinkEnabled = defaults.object(forKey: Key.menuBarBlinkEnabled) as? Bool ?? true
        launchAtLoginEnabled = SMAppService.mainApp.status == .enabled

        madhhab = defaults.string(forKey: Key.madhhab).flatMap(Madhhab.init(rawValue:)) ?? .hanafi
        lockEnabled = defaults.object(forKey: Key.lockEnabled) as? Bool ?? false
        if let raw = defaults.stringArray(forKey: Key.lockPrayers) {
            lockPrayers = Set(raw.compactMap(Prayer.init(rawValue:)))
        } else {
            lockPrayers = Set(Prayer.allCases.filter(\.notifiesByDefault))
        }
        lockTiming = defaults.string(forKey: Key.lockTiming).flatMap(LockTiming.init(rawValue:)) ?? .atTime
        lockOffsetMinutes = defaults.object(forKey: Key.lockOffsetMinutes) as? Int ?? 5
        lockDurationMinutes = defaults.object(forKey: Key.lockDurationMinutes) as? Int ?? 15
    }

    func isNotificationEnabled(for prayer: Prayer) -> Bool {
        enabledPrayers.contains(prayer)
    }

    func setNotification(for prayer: Prayer, enabled: Bool) {
        if enabled {
            enabledPrayers.insert(prayer)
        } else {
            enabledPrayers.remove(prayer)
        }
    }

    /// Snapshot handed to the scheduler.
    var notificationPreferences: NotificationPreferences {
        NotificationPreferences(
            enabled: notificationsEnabled,
            enabledPrayers: enabledPrayers,
            soundEnabled: soundEnabled,
            reminderMinutes: reminderEnabled ? reminderMinutes : nil
        )
    }
}
