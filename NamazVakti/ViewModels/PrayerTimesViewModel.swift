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

    /// Quantised icon state (colour step + blink phase) for the menu bar.
    /// Mutated only when the icon actually changes, so the MenuBarExtra label
    /// re-renders as rarely as possible.
    private(set) var menuBarIconState = MenuBarIconState(bucket: 0, blinkPhase: 0)
    private var tickerTask: Task<Void, Never>?

    /// ID of the upcoming marker whose blink alert the user dismissed by
    /// tapping "Namazı kıldım". Lapses automatically once that marker passes.
    private var prayedNextMarkerID: String?

    /// Blinking starts when less than this remains until the next marker.
    static let blinkThreshold: TimeInterval = 45 * 60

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
        updateMenuBarIcon()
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

    // MARK: - Blink alert

    /// Whether the menu bar icon should be pulsing: the feature is enabled in
    /// Settings, under 45 minutes remain to the next marker, the alert was not
    /// dismissed via "Namazı kıldım", and we are not in the Güneş → Öğle
    /// interval (there is no prayer to catch there).
    func isBlinking(now: Date = .now) -> Bool {
        guard settings.menuBarBlinkEnabled,
              let next = nextMarker(now: now),
              let remaining = timeRemaining(now: now),
              remaining > 0,
              remaining <= Self.blinkThreshold,
              previousMarker(now: now)?.prayer != .gunes,
              next.id != prayedNextMarkerID
        else { return false }
        return true
    }

    /// Stops the blink alert for the current interval; it resumes naturally
    /// when the next prayer's own window opens.
    func markPrayed(now: Date = .now) {
        prayedNextMarkerID = nextMarker(now: now)?.id
        updateMenuBarIcon(now: now)
    }

    /// Re-evaluates the icon and the ticker cadence right away. Called when a
    /// setting that affects blinking changes, so the icon does not wait for
    /// the current (up to 60 s) sleep to elapse.
    func refreshMenuBarIcon() {
        tickerTask?.cancel()
        tickerTask = nil
        startTickerIfNeeded()
    }

    // MARK: - Menu bar ticker

    /// Drives the menu bar icon. Normally the colour step is recomputed about
    /// once a minute; while the blink alert is active the ticker speeds up to
    /// step through the fade phases, and the blink cycle itself shortens as
    /// the remaining time shrinks. The observable property is only written
    /// when the icon changes, keeping MenuBarExtra label updates to a minimum
    /// (see MenuBarLabelView for why this matters).
    private func startTickerIfNeeded() {
        guard tickerTask == nil else { return }
        tickerTask = Task { [weak self] in
            while !Task.isCancelled {
                let interval = self?.tick() ?? 60
                try? await Task.sleep(for: .seconds(interval))
            }
        }
    }

    /// Advances the icon one step and returns how long to sleep until the
    /// next step.
    private func tick() -> TimeInterval {
        let now = Date.now
        guard isBlinking(now: now), let remaining = timeRemaining(now: now) else {
            updateMenuBarIcon(now: now)
            // Wake up right when the blink window opens, at the latest in 60 s.
            if let remaining = timeRemaining(now: now), remaining > Self.blinkThreshold {
                return min(60, remaining - Self.blinkThreshold)
            }
            return 60
        }

        let nextPhase = (menuBarIconState.blinkPhase + 1) % MenuBarIconCache.blinkPhases
        setMenuBarIconState(MenuBarIconState(bucket: currentBucket(now: now), blinkPhase: nextPhase))
        return Self.blinkPeriod(remaining: remaining) / Double(MenuBarIconCache.blinkPhases)
    }

    /// One full fade cycle: 4 s when the window opens, tightening to 1 s as
    /// the marker arrives, so the pulse gets more insistent.
    static func blinkPeriod(remaining: TimeInterval) -> TimeInterval {
        let fraction = max(0, min(1, remaining / blinkThreshold))
        return 1 + 3 * fraction
    }

    /// Recomputes the icon outside the blink cycle (steady, fully opaque).
    private func updateMenuBarIcon(now: Date = .now) {
        let phase = isBlinking(now: now) ? menuBarIconState.blinkPhase : 0
        setMenuBarIconState(MenuBarIconState(bucket: currentBucket(now: now), blinkPhase: phase))
    }

    private func currentBucket(now: Date) -> Int {
        let steps = Double(MenuBarIconCache.steps)
        return min(MenuBarIconCache.steps, max(0, Int(progress(now: now) * steps)))
    }

    private func setMenuBarIconState(_ state: MenuBarIconState) {
        if state != menuBarIconState {
            menuBarIconState = state
        }
    }
}
