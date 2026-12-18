//
//  PreviewSupport.swift
//  NamazVakti
//
//  Shared fixtures for Xcode previews: a canned API service, an in-memory
//  SwiftData store seeded with a month of sample days, and a helper that
//  injects the full environment the views expect. Debug builds only.
//

#if DEBUG
import Foundation
import SwiftData
import SwiftUI

// MARK: - Canned service

/// Serves fixed data so previews never touch the network.
struct PreviewEzanVaktiService: EzanVaktiService {
    func countries() async throws -> [Country] {
        [
            Country(name: "TURKIYE", nameEn: "TURKEY", id: "2"),
            Country(name: "ALMANYA", nameEn: "GERMANY", id: "13"),
        ]
    }

    func cities(countryID: String) async throws -> [City] {
        [
            City(name: "İSTANBUL", nameEn: "ISTANBUL", id: "539"),
            City(name: "ANKARA", nameEn: "ANKARA", id: "506"),
        ]
    }

    func districts(cityID: String) async throws -> [District] {
        [
            District(name: "KADIKÖY", nameEn: "KADIKOY", id: "9541"),
            District(name: "ÜSKÜDAR", nameEn: "USKUDAR", id: "9552"),
        ]
    }

    func prayerTimes(districtID: String) async throws -> [PrayerTimeDTO] {
        []
    }
}

// MARK: - Fixtures

@MainActor
enum PreviewData {
    static let location = SelectedLocation(
        countryID: "2",
        countryName: "TURKIYE",
        cityID: "539",
        cityName: "İSTANBUL",
        districtID: "9541",
        districtName: "KADIKÖY"
    )

    /// A marker usable by row/card component previews.
    static var sampleMarker: PrayerMarker {
        PrayerMarker(id: "preview-ikindi", prayer: .ikindi, date: .now.addingTimeInterval(45 * 60))
    }

    /// One month of sample days starting today, written into `context`.
    static func seedDays(into context: ModelContext) {
        let calendar = Calendar.current
        let longFormatter = DateFormatter()
        longFormatter.locale = Locale(identifier: "tr_TR")
        longFormatter.dateFormat = "d MMMM yyyy EEEE"

        for offset in 0..<30 {
            guard let date = calendar.date(byAdding: .day, value: offset, to: calendar.startOfDay(for: .now)) else { continue }
            context.insert(
                PrayerDay(
                    dayID: PrayerDay.makeID(districtID: location.districtID, date: date),
                    date: date,
                    districtID: location.districtID,
                    hicriUzun: "17 Safer 1448",
                    miladiUzun: longFormatter.string(from: date),
                    imsak: "04:07",
                    gunes: "05:52",
                    ogle: "13:16",
                    ikindi: "17:10",
                    aksam: "20:22",
                    yatsi: "22:07"
                )
            )
        }
    }
}

// MARK: - Environment injection

/// Builds the complete object graph the views expect, backed by in-memory
/// storage and the canned service.
@MainActor
struct PreviewEnvironment {
    let container: ModelContainer
    let locationStore: LocationStore
    let settingsStore: SettingsStore
    let repository: PrayerTimesRepository
    let viewModel: PrayerTimesViewModel
    let lockController: PrayerLockController

    init(hasLocation: Bool = true) {
        let configuration = ModelConfiguration(isStoredInMemoryOnly: true)
        container = try! ModelContainer(for: PrayerDay.self, configurations: configuration)

        // A throwaway defaults suite keeps previews from polluting real settings.
        let defaults = UserDefaults(suiteName: "preview-\(UUID().uuidString)")!
        locationStore = LocationStore(defaults: defaults)
        settingsStore = SettingsStore(defaults: defaults)
        if hasLocation {
            locationStore.save(PreviewData.location)
            PreviewData.seedDays(into: container.mainContext)
        }

        repository = PrayerTimesRepository(
            modelContext: container.mainContext,
            service: PreviewEzanVaktiService()
        )
        viewModel = PrayerTimesViewModel(
            repository: repository,
            locationStore: locationStore,
            notifications: NotificationScheduler(),
            settings: settingsStore
        )
        lockController = PrayerLockController(viewModel: viewModel, settings: settingsStore)
    }
}

extension View {
    /// Injects a fully seeded preview environment.
    @MainActor
    func previewEnvironment(hasLocation: Bool = true) -> some View {
        let environment = PreviewEnvironment(hasLocation: hasLocation)
        return self
            .environment(environment.locationStore)
            .environment(environment.settingsStore)
            .environment(environment.repository)
            .environment(environment.viewModel)
            .environment(environment.lockController)
            .modelContainer(environment.container)
    }
}
#endif
