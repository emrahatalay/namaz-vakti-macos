//
//  NamazVaktiApp.swift
//  NamazVakti
//
//  Composition root. Builds the SwiftData container and the shared services /
//  view models, then injects them into both the desktop window and the menu
//  bar extra so they share a single source of truth.
//

import SwiftUI
import SwiftData

@main
struct NamazVaktiApp: App {
    /// Identifier used to open the main window from the menu bar.
    static let mainWindowID = "main"

    private let modelContainer: ModelContainer

    @State private var locationStore: LocationStore
    @State private var settingsStore: SettingsStore
    @State private var repository: PrayerTimesRepository
    @State private var notifications: NotificationScheduler
    @State private var prayerViewModel: PrayerTimesViewModel
    @State private var lockController: PrayerLockController

    init() {
        let container: ModelContainer
        do {
            container = try ModelContainer(for: PrayerDay.self)
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
        modelContainer = container

        let service = URLSessionEzanVaktiService()
        let store = LocationStore()
        let settings = SettingsStore()
        let repo = PrayerTimesRepository(modelContext: container.mainContext, service: service)
        let notif = NotificationScheduler()

        _locationStore = State(initialValue: store)
        _settingsStore = State(initialValue: settings)
        _repository = State(initialValue: repo)
        _notifications = State(initialValue: notif)
        let viewModel = PrayerTimesViewModel(
            repository: repo,
            locationStore: store,
            notifications: notif,
            settings: settings
        )
        _prayerViewModel = State(initialValue: viewModel)
        _lockController = State(initialValue: PrayerLockController(viewModel: viewModel, settings: settings))
    }

    var body: some Scene {
        WindowGroup(id: Self.mainWindowID) {
            RootView()
                .sharedEnvironment(locationStore, settingsStore, repository, prayerViewModel, lockController)
                .task {
                    await notifications.requestAuthorization()
                    lockController.start()
                    await prayerViewModel.load()
                }
        }
        // Guarantee the window is presented at launch even when the previous
        // session left no restorable window state (the menu bar scene would
        // otherwise satisfy launch on its own).
        .defaultLaunchBehavior(.presented)
        .modelContainer(modelContainer)

        MenuBarExtra {
            MenuBarContentView()
                .sharedEnvironment(locationStore, settingsStore, repository, prayerViewModel, lockController)
        } label: {
            MenuBarLabelView()
                .environment(prayerViewModel)
        }
        .menuBarExtraStyle(.window)

        // Standard macOS Settings window (⌘,).
        Settings {
            SettingsView()
                .sharedEnvironment(locationStore, settingsStore, repository, prayerViewModel, lockController)
                .modelContainer(modelContainer)
        }
    }
}

private extension View {
    /// Injects the objects that both scenes depend on.
    func sharedEnvironment(
        _ store: LocationStore,
        _ settings: SettingsStore,
        _ repository: PrayerTimesRepository,
        _ prayerViewModel: PrayerTimesViewModel,
        _ lockController: PrayerLockController
    ) -> some View {
        self
            .environment(store)
            .environment(settings)
            .environment(repository)
            .environment(prayerViewModel)
            .environment(lockController)
    }
}
