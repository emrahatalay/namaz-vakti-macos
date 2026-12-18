//
//  LocationPickerView.swift
//  NamazVakti
//
//  One-time (and re-selectable) location chooser. Cascading country → city →
//  district pickers backed by the API. On save it persists the choice, pulls
//  the first month of prayer times, and refreshes the main view model.
//

import SwiftUI

struct LocationPickerView: View {
    @Environment(LocationStore.self) private var store
    @Environment(PrayerTimesRepository.self) private var repository
    @Environment(PrayerTimesViewModel.self) private var prayerViewModel

    /// When presented as a sheet to change an existing location.
    var isChange = false
    var onFinish: (() -> Void)?

    @State private var viewModel = LocationSelectionViewModel(service: URLSessionEzanVaktiService())
    @State private var countryID: String?
    @State private var cityID: String?
    @State private var districtID: String?
    @State private var isSaving = false

    var body: some View {
        VStack(spacing: 24) {
            header

            VStack(spacing: 0) {
                pickerRow(
                    title: "Ülke",
                    systemImage: "globe",
                    selection: $countryID,
                    placeholder: "Ülke seçin",
                    isLoading: viewModel.isLoadingCountries,
                    isEnabled: true
                ) {
                    ForEach(viewModel.countries) { country in
                        Text(country.name).tag(Optional(country.id))
                    }
                }

                Divider().padding(.leading, 52)

                pickerRow(
                    title: "Şehir",
                    systemImage: "building.2",
                    selection: $cityID,
                    placeholder: "Şehir seçin",
                    isLoading: viewModel.isLoadingCities,
                    isEnabled: viewModel.selectedCountry != nil
                ) {
                    ForEach(viewModel.cities) { city in
                        Text(city.name).tag(Optional(city.id))
                    }
                }

                Divider().padding(.leading, 52)

                pickerRow(
                    title: "İlçe",
                    systemImage: "mappin.and.ellipse",
                    selection: $districtID,
                    placeholder: "İlçe seçin",
                    isLoading: viewModel.isLoadingDistricts,
                    isEnabled: viewModel.selectedCity != nil
                ) {
                    ForEach(viewModel.districts) { district in
                        Text(district.name).tag(Optional(district.id))
                    }
                }
            }
            .padding(.vertical, 4)
            .background(Color.cardSurface)
            .clipShape(.rect(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(.separator)
            }

            if let error = viewModel.errorMessage {
                Label(error, systemImage: "exclamationmark.triangle.fill")
                    .font(.callout)
                    .foregroundStyle(.orange)
            }

            saveButton

            if isChange {
                Button("Vazgeç") { onFinish?() }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(32)
        .frame(width: 440)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.creamBackground)
        .tint(Color.brandGreen)
        .task { await viewModel.loadCountriesIfNeeded() }
        .onChange(of: countryID) { _, newValue in
            guard let id = newValue, let country = viewModel.countries.first(where: { $0.id == id }) else { return }
            cityID = nil
            districtID = nil
            Task { await viewModel.selectCountry(country) }
        }
        .onChange(of: cityID) { _, newValue in
            guard let id = newValue, let city = viewModel.cities.first(where: { $0.id == id }) else { return }
            districtID = nil
            Task { await viewModel.selectCity(city) }
        }
        .onChange(of: districtID) { _, newValue in
            guard let id = newValue, let district = viewModel.districts.first(where: { $0.id == id }) else { return }
            viewModel.selectDistrict(district)
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            AppLogoView(size: 68)
            Text(isChange ? "Konumu Değiştir" : "Namaz Vakti")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Color.brandGreen)
            Text("Vakitlerin gösterileceği konumu seçin.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    @ViewBuilder
    private func pickerRow<Content: View>(
        title: LocalizedStringResource,
        systemImage: String,
        selection: Binding<String?>,
        placeholder: LocalizedStringResource,
        isLoading: Bool,
        isEnabled: Bool,
        @ViewBuilder content: () -> Content
    ) -> some View {
        HStack(spacing: 12) {
            Label(title, systemImage: systemImage)
                .labelStyle(.iconOnly)
                .font(.system(size: 16))
                .foregroundStyle(Color.brandGreen)
                .frame(width: 24)

            Text(title)
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .leading)

            Picker(title, selection: selection) {
                Text(placeholder).tag(String?.none)
                content()
            }
            .labelsHidden()
            .disabled(!isEnabled || isLoading)

            Spacer(minLength: 0)

            if isLoading {
                ProgressView().controlSize(.small)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    private var saveButton: some View {
        Button {
            save()
        } label: {
            HStack {
                if isSaving { ProgressView().controlSize(.small) }
                Text(isSaving ? "Kaydediliyor…" : "Kaydet ve Vakitleri Getir")
                    .fontWeight(.semibold)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 4)
        }
        .buttonStyle(.borderedProminent)
        .controlSize(.large)
        .disabled(!viewModel.canSave || isSaving)
    }

    private func save() {
        guard let selection = viewModel.makeSelection() else { return }
        isSaving = true
        Task {
            store.save(selection)
            await repository.refresh(districtID: selection.districtID)
            await prayerViewModel.load()
            isSaving = false
            onFinish?()
        }
    }
}

#if DEBUG
#Preview("İlk Kurulum") {
    LocationPickerView()
        .previewEnvironment(hasLocation: false)
}

#Preview("Konum Değiştirme") {
    LocationPickerView(isChange: true)
        .previewEnvironment()
}
#endif
