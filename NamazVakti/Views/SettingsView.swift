//
//  SettingsView.swift
//  NamazVakti
//
//  Settings sheet reachable from the main window's toolbar. Groups everything
//  the user can tune: per-prayer notification toggles, notification sound, an
//  early reminder, the saved location, and app info. Any change to the
//  notification preferences immediately reschedules the pending notifications.
//

import SwiftUI
import UserNotifications
import AppKit

struct SettingsView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(LocationStore.self) private var locationStore
    @Environment(PrayerTimesViewModel.self) private var viewModel
    @Environment(\.dismiss) private var dismiss

    /// Called when the user wants to change the saved location; the parent
    /// presents the location picker after this sheet closes.
    var onChangeLocation: () -> Void = {}

    @State private var authorizationStatus: UNAuthorizationStatus?

    var body: some View {
        @Bindable var settings = settings

        NavigationStack {
            Form {
                if authorizationStatus == .denied {
                    permissionSection
                }

                Section {
                    Toggle("Sistem açılışında başlat", isOn: $settings.launchAtLoginEnabled)
                    Toggle("Bildirimler", isOn: $settings.notificationsEnabled)
                    Toggle("Bildirim sesi", isOn: $settings.soundEnabled)
                        .disabled(!settings.notificationsEnabled)
                } header: {
                    Text("Genel")
                } footer: {
                    Text("Bildirimler kapalıyken hiçbir vakit için bildirim gönderilmez.")
                }

                Section {
                    ForEach(Prayer.allCases) { prayer in
                        Toggle(isOn: prayerBinding(prayer)) {
                            Label(prayer.displayName, systemImage: prayer.symbolName)
                        }
                    }
                    .disabled(!settings.notificationsEnabled)
                } header: {
                    Text("Vakit Bildirimleri")
                } footer: {
                    Text("Güneş bir namaz vakti değildir; bildirimi varsayılan olarak kapalıdır.")
                }

                Section {
                    Group {
                        Toggle("Vakitten önce hatırlat", isOn: $settings.reminderEnabled)
                        if settings.reminderEnabled {
                            Picker("Ne kadar önce", selection: $settings.reminderMinutes) {
                                ForEach([5, 10, 15, 30, 45, 60], id: \.self) { minutes in
                                    Text("\(minutes) dakika").tag(minutes)
                                }
                            }
                        }
                    }
                    .disabled(!settings.notificationsEnabled)
                } header: {
                    Text("Erken Hatırlatma")
                } footer: {
                    Text("Açık bildirimi olan her vakit için, vakit girmeden önce ayrıca bir hatırlatma gönderilir.")
                }

                Section {
                    Toggle("Vakit daralınca simge yanıp sönsün", isOn: $settings.menuBarBlinkEnabled)
                } header: {
                    Text("Menü Çubuğu")
                } footer: {
                    Text("Sıradaki vakte 45 dakikadan az kaldığında menü çubuğu simgesi yanıp sönerek uyarır ve vakit yaklaştıkça hızlanır. Güneş ile Öğle arasında uyarı yapılmaz.")
                }

                locationSection
                developerSection
                aboutSection
            }
            .formStyle(.grouped)
            .navigationTitle("Ayarlar")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tamam") { dismiss() }
                }
            }
        }
        .frame(width: 440, height: 620)
        .task {
            authorizationStatus = await viewModel.notificationAuthorizationStatus()
        }
        .onChange(of: settings.notificationPreferences) {
            Task { await viewModel.rescheduleNotifications() }
        }
        .onChange(of: settings.menuBarBlinkEnabled) {
            viewModel.refreshMenuBarIcon()
        }
    }

    // MARK: - Sections

    /// Shown only when the user has declined notification permission.
    private var permissionSection: some View {
        Section {
            Label {
                Text("Bildirim izni kapalı. Bildirim almak için Sistem Ayarları'ndan izin verin.")
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(.orange)
            }
            Button("Sistem Ayarları'nı Aç") {
                if let url = URL(string: "x-apple.systempreferences:com.apple.preference.notifications") {
                    NSWorkspace.shared.open(url)
                }
            }
        }
    }

    private var locationSection: some View {
        Section("Konum") {
            if let location = locationStore.selected {
                LabeledContent("Ülke", value: location.countryName)
                LabeledContent("Şehir", value: location.cityName)
                LabeledContent("İlçe", value: location.districtName)
            }
            Button("Konumu Değiştir…") {
                dismiss()
                onChangeLocation()
            }
        }
    }

    private var developerSection: some View {
        Section("Geliştirici") {
            LabeledContent("Ad", value: "Emrah Atalay")
            if let url = URL(string: "https://github.com/emrahatalay") {
                Link(destination: url) {
                    LabeledContent("GitHub", value: "github.com/emrahatalay")
                }
            }
            if let url = URL(string: "https://instagram.com/emrahatalay.ai") {
                Link(destination: url) {
                    LabeledContent("Instagram", value: "@emrahatalay.ai")
                }
            }
        }
    }

    private var aboutSection: some View {
        Section("Hakkında") {
            LabeledContent("Sürüm", value: appVersion)
            LabeledContent("Vakit Kaynağı", value: "Diyanet İşleri Başkanlığı")
        }
    }

    // MARK: - Helpers

    private func prayerBinding(_ prayer: Prayer) -> Binding<Bool> {
        Binding(
            get: { settings.isNotificationEnabled(for: prayer) },
            set: { settings.setNotification(for: prayer, enabled: $0) }
        )
    }

    private var appVersion: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String
        if let build, build != version {
            return "\(version) (\(build))"
        }
        return version
    }
}

#if DEBUG
#Preview {
    SettingsView()
        .previewEnvironment()
}
#endif
