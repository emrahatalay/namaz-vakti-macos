//
//  LocationSelectionViewModel.swift
//  NamazVakti
//
//  Drives the one-time location picker: cascading country → city → district
//  lookups against the API, with loading and error state for each step.
//

import Foundation

@Observable
@MainActor
final class LocationSelectionViewModel {
    private let service: EzanVaktiService

    // Directory data.
    private(set) var countries: [Country] = []
    private(set) var cities: [City] = []
    private(set) var districts: [District] = []

    // Current selections.
    var selectedCountry: Country?
    var selectedCity: City?
    var selectedDistrict: District?

    // Per-step loading flags.
    private(set) var isLoadingCountries = false
    private(set) var isLoadingCities = false
    private(set) var isLoadingDistricts = false

    private(set) var errorMessage: String?

    init(service: EzanVaktiService) {
        self.service = service
    }

    var canSave: Bool {
        selectedCountry != nil && selectedCity != nil && selectedDistrict != nil
    }

    // MARK: - Loading

    func loadCountriesIfNeeded() async {
        guard countries.isEmpty else { return }
        isLoadingCountries = true
        errorMessage = nil
        defer { isLoadingCountries = false }
        do {
            countries = try await service.countries()
        } catch {
            errorMessage = message(for: error)
        }
    }

    func selectCountry(_ country: Country) async {
        selectedCountry = country
        selectedCity = nil
        selectedDistrict = nil
        cities = []
        districts = []

        isLoadingCities = true
        errorMessage = nil
        defer { isLoadingCities = false }
        do {
            cities = try await service.cities(countryID: country.id)
        } catch {
            errorMessage = message(for: error)
        }
    }

    func selectCity(_ city: City) async {
        selectedCity = city
        selectedDistrict = nil
        districts = []

        isLoadingDistricts = true
        errorMessage = nil
        defer { isLoadingDistricts = false }
        do {
            districts = try await service.districts(cityID: city.id)
        } catch {
            errorMessage = message(for: error)
        }
    }

    func selectDistrict(_ district: District) {
        selectedDistrict = district
    }

    // MARK: - Result

    func makeSelection() -> SelectedLocation? {
        guard let country = selectedCountry,
              let city = selectedCity,
              let district = selectedDistrict else { return nil }
        return SelectedLocation(
            countryID: country.id,
            countryName: country.name,
            cityID: city.id,
            cityName: city.name,
            districtID: district.id,
            districtName: district.name
        )
    }

    private func message(for error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
    }
}
