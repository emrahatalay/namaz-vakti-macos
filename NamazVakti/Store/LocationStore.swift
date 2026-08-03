//
//  LocationStore.swift
//  NamazVakti
//
//  Persists the user's one-time location choice (country → city → district) in
//  UserDefaults. `RootView` uses `selected` to decide between onboarding and
//  the main UI.
//

import Foundation

/// The user's saved location. Names are kept for display so the app never has
/// to re-query the directory endpoints just to show where it is.
struct SelectedLocation: Codable, Equatable {
    var countryID: String
    var countryName: String
    var cityID: String
    var cityName: String
    var districtID: String
    var districtName: String

    /// e.g. "İSTANBUL · KADIKÖY"
    var displayName: String {
        "\(cityName) · \(districtName)"
    }
}

@Observable
@MainActor
final class LocationStore {
    private let defaults: UserDefaults
    private let storageKey = "selectedLocation"

    private(set) var selected: SelectedLocation?

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: storageKey),
           let value = try? JSONDecoder().decode(SelectedLocation.self, from: data) {
            selected = value
        }
    }

    var hasSelection: Bool { selected != nil }

    func save(_ location: SelectedLocation) {
        selected = location
        if let data = try? JSONEncoder().encode(location) {
            defaults.set(data, forKey: storageKey)
        }
    }

    func clear() {
        selected = nil
        defaults.removeObject(forKey: storageKey)
    }
}
