//
//  PrayerTimesViewModel.swift
//  NamazVakti
//
//  Presents the cached prayer times: today's markers, the next upcoming marker,
//  progress through the current interval (for the menu bar colour), and refresh
//  orchestration. Time-dependent values are computed from a `now` supplied by
//  the view's `TimelineView`, so the view model holds no timer of its own.
//

import Foundation
import SwiftUI
import UserNotifications

/// One prayer marker at an absolute point in time.
struct PrayerMarker: Identifiable, Hashable {
    let id: String
    let prayer: Prayer
    let date: Date
}

@Observable
@MainActor
final class PrayerTimesViewModel {
    private let repository: PrayerTimesRepository
    private let locationStore: LocationStore
    private let notifications: NotificationScheduler
    private let settings: SettingsStore

    /// Cached future days (today onward), ascending.
    private(set) var days: [PrayerDay] = []
    /// Every marker across the cache, flattened and sorted by time.
    private(set) var markers: [PrayerMarker] = []

    /// Quantised urgency step (0...MenuBarIconCache.steps) for the menu bar
    /// icon colour. Mutated only when the step actually changes, so the
    /// MenuBarExtra label re-renders as rarely as possible.
    private(set) var menuBarBucket = 0
    private var tickerTask: Task<Void, Never>?

    init(
        repository: PrayerTimesRepository,
        locationStore: LocationStore,
        notifications: NotificationScheduler,
        settings: SettingsStore
    ) {
        self.repository = repository
        self.locationStore = locationStore
        self.notifications = notifications
        self.settings = settings
    }

    var isRefreshing: Bool { repository.isRefreshing }
    var errorMessage: String? { repository.lastError }
    var location: SelectedLocation? { locationStore.selected }

    /// Today's cached record, if any.
    var today: PrayerDay? {
        let start = Calendar.current.startOfDay(for: .now)
        return days.first { Calendar.current.isDate($0.date, inSameDayAs: start) }
    }

    // MARK: - Lifecycle

    /// Refills the cache if it is running low, then reloads local state and
    /// reschedules notifications.
    func load() async {
        startTickerIfNeeded()
        guard let districtID = locationStore.selected?.districtID else { return }
        await repository.refreshIfNeeded(districtID: districtID)
        reload()
        updateMenuBarBucket()
        await rescheduleNotifications()
    }

    /// Forces a network refresh regardless of cache size (manual refresh).
    func forceRefresh() async {
        guard let districtID = locationStore.selected?.districtID else { return }
        await repository.refresh(districtID: districtID)
        reload()
        await rescheduleNotifications()
    }

    /// Re-applies the current notification preferences to the pending set.
    /// Called after any settings change and after every cache refresh.
    func rescheduleNotifications() async {
        await notifications.reschedule(from: days, preferences: settings.notificationPreferences)
    }

    /// System notification permission, surfaced by the Settings screen.
    func notificationAuthorizationStatus() async -> UNAuthorizationStatus {
        await notifications.authorizationStatus()
    }

    private func reload() {
        guard let districtID = locationStore.selected?.districtID else {
            days = []
            markers = []
            return
        }
        days = repository.upcomingDays(districtID: districtID)
        markers = days.flatMap { day in
            Prayer.allCases.compactMap { prayer -> PrayerMarker? in
                guard let date = day.time(for: prayer) else { return nil }
                return PrayerMarker(id: "\(day.dayID)-\(prayer.rawValue)", prayer: prayer, date: date)
            }
        }
        .sorted { $0.date < $1.date }
    }

    // MARK: - Time-based snapshot

    /// The next marker strictly after `now`.
    func nextMarker(now: Date = .now) -> PrayerMarker? {
        markers.first { $0.date > now }
    }

    /// The most recent marker at or before `now`.
    func previousMarker(now: Date = .now) -> PrayerMarker? {
        markers.last { $0.date <= now }
    }

    /// How far we are through the current interval (previous → next), 0...1.
    func progress(now: Date = .now) -> Double {
        guard let next = nextMarker(now: now) else { return 1 }
        guard let previous = previousMarker(now: now) else { return 0 }
        let total = next.date.timeIntervalSince(previous.date)
        guard total > 0 else { return 0 }
        return now.timeIntervalSince(previous.date) / total
    }

    /// Menu bar colour: green when there's time, red as the marker approaches.
    func menuBarColor(now: Date = .now) -> Color {
        .urgency(progress: progress(now: now))
    }

    /// Seconds until the next marker.
    func timeRemaining(now: Date = .now) -> TimeInterval? {
        guard let next = nextMarker(now: now) else { return nil }
        return max(0, next.date.timeIntervalSince(now))
    }

    /// Today's six markers, for list display.
    func todayMarkers() -> [PrayerMarker] {
        guard let today else { return [] }
        return Prayer.allCases.compactMap { prayer in
            guard let date = today.time(for: prayer) else { return nil }
            return PrayerMarker(id: "\(today.dayID)-\(prayer.rawValue)", prayer: prayer, date: date)
        }
    }

    /// Which of today's markers is currently active (the interval we're in).
    func activePrayer(now: Date = .now) -> Prayer? {
        previousMarker(now: now)?.prayer
    }

    // MARK: - Menu bar ticker

    /// Recomputes the menu bar colour step once a minute. The observable
    /// property is only written when the step changes, keeping MenuBarExtra
    /// label updates to a minimum (see MenuBarLabelView for why this matters).
    private func startTickerIfNeeded() {
        guard tickerTask == nil else { return }
        tickerTask = Task { [weak self] in
            while !Task.isCancelled {
                self?.updateMenuBarBucket()
                try? await Task.sleep(for: .seconds(60))
            }
        }
    }

    private func updateMenuBarBucket() {
        let steps = Double(MenuBarIconCache.steps)
        let bucket = min(MenuBarIconCache.steps, max(0, Int(progress() * steps)))
        if bucket != menuBarBucket {
            menuBarBucket = bucket
        }
    }
}
