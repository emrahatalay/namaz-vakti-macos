//
//  SettingsView.swift
//  NamazVakti
//
//  Native macOS Settings window (⌘,) with one tab per topic: general,
//  notifications, location and about. Any change to the notification
//  preferences immediately reschedules the pending notifications.
//

import SwiftUI
import UserNotifications
import AppKit

struct SettingsView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(PrayerTimesViewModel.self) private var viewModel

    var body: some View {
        TabView {
            Tab("Genel", systemImage: "gearshape") {
                GeneralSettingsPane()
            }
            Tab("Bildirimler", systemImage: "bell.badge") {
                NotificationSettingsPane()
            }
            Tab("Namaz Kilidi", systemImage: "lock.shield") {
                LockSettingsPane()
            }
            Tab("Konum", systemImage: "location") {
                LocationSettingsPane()
            }
            Tab("Hakkında", systemImage: "info.circle") {
                AboutSettingsPane()
            }
        }
        .scenePadding()
        .frame(width: 520, height: 500)
        .scrollContentBackground(.hidden)
        .background(Color.creamBackground)
        .tint(Color.brandGreen)
        .onChange(of: settings.notificationPreferences) {
            Task { await viewModel.rescheduleNotifications() }
        }
        .onChange(of: settings.menuBarBlinkEnabled) {
            viewModel.refreshMenuBarIcon()
        }
    }
}

// MARK: - General

/// Form sections for general options; embedded in several screens.
private struct GeneralSections: View {
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        @Bindable var settings = settings

        Group {
            Section {
                Picker("Mezhep", selection: $settings.madhhab) {
                    ForEach(Madhhab.allCases) { madhhab in
                        Text(madhhab.displayName).tag(madhhab)
                    }
                }
            } header: {
                Text("Namaz")
            } footer: {
                Text("Kilit ekranında gösterilen rekât sayılarını belirler. \(settings.madhhab.note) Ayrıntılar için bir din görevlisine danışın.")
            }

            Section {
                Toggle("Sistem açılışında başlat", isOn: $settings.launchAtLoginEnabled)
            }

            Section {
                Toggle("Vakit daralınca simge yanıp sönsün", isOn: $settings.menuBarBlinkEnabled)
            } header: {
                Text("Menü Çubuğu")
            } footer: {
                Text("Sıradaki vakte 45 dakikadan az kaldığında menü çubuğu simgesi yanıp sönerek uyarır ve vakit yaklaştıkça hızlanır. Güneş ile Öğle arasında uyarı yapılmaz.")
            }
        }
    }
}

private struct GeneralSettingsPane: View {
    var body: some View {
        Form { GeneralSections() }
            .formStyle(.grouped)
    }
}

// MARK: - Notifications

struct NotificationSettingsPane: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(PrayerTimesViewModel.self) private var viewModel

    @State private var authorizationStatus: UNAuthorizationStatus?

    var body: some View {
        @Bindable var settings = settings

        Form {
            if authorizationStatus == .denied {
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

            Section {
                Toggle("Bildirimler", isOn: $settings.notificationsEnabled)
                Toggle("Bildirim sesi", isOn: $settings.soundEnabled)
                    .disabled(!settings.notificationsEnabled)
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
                Toggle("Vakitten önce hatırlat", isOn: $settings.reminderEnabled)
                if settings.reminderEnabled {
                    Picker("Ne kadar önce", selection: $settings.reminderMinutes) {
                        ForEach([5, 10, 15, 30, 45, 60], id: \.self) { minutes in
                            Text("\(minutes) dakika").tag(minutes)
                        }
                    }
                }
            } header: {
                Text("Erken Hatırlatma")
            } footer: {
                Text("Açık bildirimi olan her vakit için, vakit girmeden önce ayrıca bir hatırlatma gönderilir.")
            }
            .disabled(!settings.notificationsEnabled)
        }
        .formStyle(.grouped)
        .task {
            authorizationStatus = await viewModel.notificationAuthorizationStatus()
        }
    }

    private func prayerBinding(_ prayer: Prayer) -> Binding<Bool> {
        Binding(
            get: { settings.isNotificationEnabled(for: prayer) },
            set: { settings.setNotification(for: prayer, enabled: $0) }
        )
    }
}

// MARK: - Prayer lock

struct LockSettingsPane: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(PrayerLockController.self) private var lockController

    var body: some View {
        @Bindable var settings = settings

        Form {
            Section {
                Toggle("Namaz vaktinde bilgisayarı kilitle", isOn: $settings.lockEnabled)
            } footer: {
                Text("Kilit süresince ekran tamamen kaplanır ve süre dolana kadar bilgisayar kullanılamaz. Kilitten 1 dakika önce bildirim ve ekranda bir uyarı gösterilir.")
            }

            Group {
                Section {
                    Picker("Ne zaman", selection: $settings.lockTiming) {
                        ForEach(LockTiming.allCases) { timing in
                            Text(timing.displayName).tag(timing)
                        }
                    }
                    if settings.lockTiming != .atTime {
                        Picker("Kaç dakika", selection: $settings.lockOffsetMinutes) {
                            ForEach([1, 2, 5, 10, 15, 20, 30], id: \.self) { minutes in
                                Text("\(minutes) dakika").tag(minutes)
                            }
                        }
                    }
                    Picker("Kilit süresi", selection: $settings.lockDurationMinutes) {
                        ForEach([5, 10, 15, 20, 30, 45, 60], id: \.self) { minutes in
                            Text("\(minutes) dakika").tag(minutes)
                        }
                    }
                } header: {
                    Text("Zamanlama")
                }

                Section {
                    ForEach(Prayer.allCases) { prayer in
                        Toggle(isOn: prayerBinding(prayer)) {
                            Label(prayer.displayName, systemImage: prayer.symbolName)
                        }
                    }
                } header: {
                    Text("Kilitlenecek Vakitler")
                } footer: {
                    Text("Güneş bir namaz vakti değildir; varsayılan olarak kapalıdır.")
                }

                Section {
                    Button("Kilit Ekranını Dene (\(Int(PrayerLockController.testDuration)) sn)") {
                        lockController.startTest()
                    }
                    Button("Uyarı ve Kilidi Dene (tüm akış)") {
                        lockController.startTest(withWarning: true)
                    }
                } footer: {
                    Text("Ekranı kısa süreliğine kilitleyerek nasıl göründüğünü gösterir. Tüm akış önce uyarıyı, ardından kilidi gösterir.")
                }
            }
            .disabled(!settings.lockEnabled)
        }
        .formStyle(.grouped)
    }

    private func prayerBinding(_ prayer: Prayer) -> Binding<Bool> {
        Binding(
            get: { settings.lockPrayers.contains(prayer) },
            set: { isOn in
                if isOn {
                    settings.lockPrayers.insert(prayer)
                } else {
                    settings.lockPrayers.remove(prayer)
                }
            }
        )
    }
}

// MARK: - Location

/// Form sections showing the saved location and a button to change it.
private struct LocationSections: View {
    @Environment(LocationStore.self) private var locationStore
    @State private var isChangingLocation = false

    var body: some View {
        Group {
            Section("Kayıtlı Konum") {
                if let location = locationStore.selected {
                    LabeledContent("Ülke", value: location.countryName)
                    LabeledContent("Şehir", value: location.cityName)
                    LabeledContent("İlçe", value: location.districtName)
                } else {
                    Text("Henüz bir konum seçilmedi.")
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Button("Konumu Değiştir…") { isChangingLocation = true }
            }
        }
        .sheet(isPresented: $isChangingLocation) {
            LocationPickerView(isChange: true) { isChangingLocation = false }
        }
    }
}

private struct LocationSettingsPane: View {
    var body: some View {
        Form { LocationSections() }
            .formStyle(.grouped)
    }
}

// MARK: - About

/// Form sections with app version, data source and developer links.
private struct AboutSections: View {
    var body: some View {
        Group {
            Section {
                VStack(spacing: 6) {
                    AppLogoView(size: 56)
                    Text("Namaz Vakti")
                        .font(.title2.bold())
                    Text("Sürüm \(appVersion)")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
            }

            Section {
                LabeledContent("Vakit Kaynağı", value: "Diyanet İşleri Başkanlığı")
            }

            Section("Geliştirici") {
                LabeledContent("Ad", value: "Emrah Atalay")
                if let url = URL(string: "https://github.com/emrahatalay") {
                    LabeledContent("GitHub") {
                        Link("github.com/emrahatalay", destination: url)
                    }
                }
                if let url = URL(string: "https://instagram.com/emrahatalay.ai") {
                    LabeledContent("Instagram") {
                        Link("@emrahatalay.ai", destination: url)
                    }
                }
            }
        }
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

private struct AboutSettingsPane: View {
    var body: some View {
        Form { AboutSections() }
            .formStyle(.grouped)
    }
}

/// Everything that is not notifications or the lock, on one page.
struct AppSettingsPane: View {
    var body: some View {
        Form {
            GeneralSections()
            LocationSections()
            AboutSections()
        }
        .formStyle(.grouped)
    }
}

#if DEBUG
#Preview {
    SettingsView()
        .previewEnvironment()
}
#endif
