//
//  PrayerLockController.swift
//  NamazVakti
//
//  Decides when the computer should be locked for prayer and drives the
//  warning and the lock screen. State is derived purely from the wall clock and
//  the cached prayer markers, so relaunching the app mid-lock resumes the lock
//  for the remaining time instead of bypassing it.
//
//  Flow per prayer: idle → warning (1 minute before) → locked (for the
//  configured duration) → idle.
//
//  The lock is a full-screen overlay on every display (see
//  `LockWindowPresenter`), not the macOS login lock: sandboxed apps have no
//  public API for the latter.
//

import Foundation
import SwiftUI
import AppKit
import UserNotifications

@Observable
@MainActor
final class PrayerLockController {
    enum State: Equatable {
        case idle
        /// The lock engages at `lockAt`.
        case warning(title: String, lockAt: Date)
        /// The screen is locked until `until`.
        case locked(title: String, prayer: Prayer?, start: Date, until: Date)
    }

    /// How long before the lock the warning appears.
    static let warningLead: TimeInterval = 60
    /// Length of the lock started from Settings' "try it" button.
    static let testDuration: TimeInterval = 10
    /// Warning length when trying the whole flow from Settings.
    static let testWarningLead: TimeInterval = 8

    private(set) var state: State = .idle

    private let viewModel: PrayerTimesViewModel
    private let settings: SettingsStore
    private let lockWindows = LockWindowPresenter()
    private let warningPanel = WarningPanelPresenter()
    private var task: Task<Void, Never>?
    /// Keeps macOS from napping this menu-bar app, which would delay the
    /// warning and the lock by seconds or minutes while it is in the background.
    private var activity: NSObjectProtocol?
    private var testLockAt: Date?
    private var testUntil: Date?

    /// Window/notification APIs are unavailable in the Xcode preview process.
    private let isPreview = ProcessInfo.processInfo.environment["XCODE_RUNNING_FOR_PREVIEWS"] == "1"

    init(viewModel: PrayerTimesViewModel, settings: SettingsStore) {
        self.viewModel = viewModel
        self.settings = settings
    }

    // MARK: - Lifecycle

    /// Starts the evaluation loop. Safe to call repeatedly.
    func start() {
        guard !isPreview, task == nil else { return }
        activity = ProcessInfo.processInfo.beginActivity(
            options: [.userInitiatedAllowingIdleSystemSleep],
            reason: String(localized: "Namaz vakti uyarısı ve kilidi zamanında göstermek için", comment: "Reason for keeping the app awake in the background (process activity description)")
        )
        task = Task { [weak self] in
            while !Task.isCancelled {
                let interval = self?.evaluate() ?? 5
                try? await Task.sleep(for: .seconds(interval))
            }
        }
    }

    /// Locks the screen for a few seconds so the user can see what it looks like.
    func startTest(withWarning: Bool = false) {
        let lockAt = Date.now.addingTimeInterval(withWarning ? Self.testWarningLead : 0)
        testLockAt = lockAt
        testUntil = lockAt.addingTimeInterval(Self.testDuration)
        _ = evaluate()
    }

    // MARK: - Evaluation

    /// Recomputes the state and returns how long to sleep before the next check.
    private func evaluate(now: Date = .now) -> TimeInterval {
        let (newState, nextWake) = computeState(now: now)
        if newState != state {
            transition(from: state, to: newState)
            state = newState
        }
        switch newState {
        case .idle: return min(5, max(0.5, nextWake))
        case .warning, .locked: return 1
        }
    }

    private func computeState(now: Date) -> (State, nextWake: TimeInterval) {
        if let testUntil, let testLockAt {
            if now < testLockAt {
                return (.warning(title: String(localized: "Deneme", comment: "Title shown while the user tries the lock screen from Settings"), lockAt: testLockAt), 1)
            }
            if now < testUntil {
                return (.locked(title: String(localized: "Deneme", comment: "Title shown while the user tries the lock screen from Settings"), prayer: .ikindi, start: testLockAt, until: testUntil), 1)
            }
            self.testUntil = nil
            self.testLockAt = nil
        }
        guard settings.lockEnabled else { return (.idle, 5) }

        let offset = settings.lockOffsetSeconds
        let duration = TimeInterval(settings.lockDurationMinutes * 60)
        var untilNextWarning = 5.0

        for marker in viewModel.markers where settings.lockPrayers.contains(marker.prayer) {
            let start = marker.date.addingTimeInterval(offset)
            let end = start.addingTimeInterval(duration)
            let title = String(localized: "\(marker.prayer.displayName) namazı", comment: "Name of a prayer, e.g. 'Asr prayer'. The variable is the prayer time name.")

            if now >= start && now < end {
                return (.locked(title: title, prayer: marker.prayer, start: start, until: end), 1)
            }
            if now >= start.addingTimeInterval(-Self.warningLead) && now < start {
                return (.warning(title: title, lockAt: start), 1)
            }
            if start > now {
                untilNextWarning = min(untilNextWarning, start.addingTimeInterval(-Self.warningLead).timeIntervalSince(now))
            }
        }
        return (.idle, untilNextWarning)
    }

    // MARK: - Side effects

    private func transition(from old: State, to new: State) {
        // Tear down whatever the old state showed.
        switch old {
        case .idle: break
        case .warning: warningPanel.hide()
        case .locked: lockWindows.hide()
        }

        switch new {
        case .idle:
            break
        case .warning(let title, let lockAt):
            warningPanel.show(title: title, lockAt: lockAt)
            NSSound.beep()
            postWarningNotification(title: title)
        case .locked(let title, let prayer, let start, let until):
            lockWindows.show(title: title, prayer: prayer, madhhab: settings.madhhab, start: start, until: until)
        }
    }

    private func postWarningNotification(title: String) {
        let content = UNMutableNotificationContent()
        content.title = String(localized: "Bilgisayar 1 dakika sonra kilitlenecek", comment: "Notification title: the computer will lock in one minute")
        content.body = String(localized: "\(title) için ekran kilitlenecek. Çalışmanı kaydet.", comment: "Notification body. The variable is the prayer name, e.g. 'Asr prayer'. Asks the user to save their work.")
        content.sound = .default
        content.interruptionLevel = .timeSensitive
        let request = UNNotificationRequest(identifier: "prayer-lock-warning", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}

// MARK: - Lock screen windows

/// Covers every display with a borderless window above everything else and
/// restricts the system UI (Dock, menu bar, app switching, force quit) while
/// shown.
@MainActor
private final class LockWindowPresenter {
    private final class LockWindow: NSWindow {
        override var canBecomeKey: Bool { true }
        override var canBecomeMain: Bool { true }
    }

    private var windows: [NSWindow] = []
    private var observers: [NSObjectProtocol] = []
    private var current: (title: String, prayer: Prayer?, madhhab: Madhhab, start: Date, until: Date)?
    private var previousOptions: NSApplication.PresentationOptions = []

    func show(title: String, prayer: Prayer?, madhhab: Madhhab, start: Date, until: Date) {
        current = (title, prayer, madhhab, start, until)
        previousOptions = NSApp.presentationOptions

        NSApp.presentationOptions = [
            .hideDock, .hideMenuBar,
            .disableProcessSwitching, .disableForceQuit, .disableHideApplication
        ]
        rebuildWindows()

        let center = NotificationCenter.default
        // Take focus back if something steals it.
        observers.append(center.addObserver(
            forName: NSApplication.didResignActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.reclaimFocus() }
        })
        // Cover displays that are plugged in while locked.
        observers.append(center.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.rebuildWindows() }
        })
    }

    func hide() {
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = []
        current = nil
        windows.forEach { $0.orderOut(nil) }
        windows = []
        NSApp.presentationOptions = previousOptions
    }

    private func rebuildWindows() {
        guard let current else { return }
        windows.forEach { $0.orderOut(nil) }
        windows = NSScreen.screens.map { screen in
            let window = LockWindow(
                contentRect: screen.frame,
                styleMask: [.borderless],
                backing: .buffered,
                defer: false,
                screen: screen
            )
            window.level = NSWindow.Level(rawValue: Int(CGShieldingWindowLevel()))
            window.collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
            window.isReleasedWhenClosed = false
            window.isOpaque = false
            window.backgroundColor = .clear
            window.contentView = NSHostingView(rootView: LockScreenView(title: current.title, prayer: current.prayer, madhhab: current.madhhab, start: current.start, until: current.until, topInset: screen.safeAreaInsets.top))
            window.setFrame(screen.frame, display: true)
            window.orderFrontRegardless()
            return window
        }
        reclaimFocus()
    }

    private func reclaimFocus() {
        guard current != nil else { return }
        NSApp.activate(ignoringOtherApps: true)
        windows.first?.makeKeyAndOrderFront(nil)
    }
}

// MARK: - Warning panel

/// Small floating panel in the top-right corner of the main display showing
/// the countdown to the lock. It never takes focus away from the user's work.
@MainActor
private final class WarningPanelPresenter {
    private var panel: NSPanel?

    func show(title: String, lockAt: Date) {
        hide()
        let size = CGSize(width: 380, height: 110)
        let panel = NSPanel(
            contentRect: CGRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.isFloatingPanel = true
        // NSPanel hides itself whenever the app is inactive by default, and this
        // app is almost always inactive (menu bar only), so opt out.
        panel.hidesOnDeactivate = false
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.isReleasedWhenClosed = false
        panel.contentView = NSHostingView(rootView: LockWarningView(title: title, lockAt: lockAt))

        if let frame = NSScreen.main?.visibleFrame {
            panel.setFrameOrigin(CGPoint(x: frame.maxX - size.width - 16, y: frame.maxY - size.height - 16))
        }
        panel.orderFrontRegardless()
        self.panel = panel
    }

    func hide() {
        panel?.orderOut(nil)
        panel = nil
    }
}
