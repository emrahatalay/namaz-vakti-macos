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
