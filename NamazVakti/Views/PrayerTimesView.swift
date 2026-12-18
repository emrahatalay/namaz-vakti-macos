//
//  PrayerTimesView.swift
//  NamazVakti
//
//  Main desktop window: a sidebar (logo, sections, saved location) and a detail
//  area. "Vakitler" shows the header, the next-prayer hero card, today's
//  prayers and the upcoming days; the other sections reuse the settings panes.
//  Live values are driven by `TimelineView`. Colours adapt to light and dark.
//

import SwiftUI

/// Sections reachable from the sidebar.
private enum SidebarItem: String, CaseIterable, Identifiable {
    case times
    case notifications
    case lock
    case settings

    var id: String { rawValue }

    var title: LocalizedStringResource {
        switch self {
        case .times: return "Vakitler"
        case .notifications: return "Bildirimler"
        case .lock: return "Namaz Kilidi"
        case .settings: return "Ayarlar"
        }
    }

    var symbol: String {
        switch self {
        case .times: return "clock"
        case .notifications: return "bell"
        case .lock: return "lock.shield"
        case .settings: return "gearshape"
        }
    }
}

struct PrayerTimesView: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel
    @State private var selection: SidebarItem? = .times
    @State private var isChangingLocation = false

    var body: some View {
        NavigationSplitView {
            sidebar
                .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
        } detail: {
            detail
                .background(Color.creamBackground)
        }
        .tint(Color.brandGreen)
        .sheet(isPresented: $isChangingLocation) {
            LocationPickerView(isChange: true) { isChangingLocation = false }
        }
        .task { await viewModel.load() }
    }

    // MARK: - Sidebar

    private var sidebar: some View {
        VStack(spacing: 0) {
            VStack(spacing: 10) {
                AppLogoView(size: 80)
                Text("Namaz Vakti")
                    .font(.title2.weight(.bold))
                    .foregroundStyle(Color.brandGreen)
            }
            .padding(.top, 8)
            .padding(.bottom, 12)

            // Custom rows instead of List selection so the highlight uses the
            // brand green rather than the system accent colour.
            VStack(spacing: 4) {
                ForEach(SidebarItem.allCases) { item in
                    let isSelected = (selection ?? .times) == item
                    Button {
                        selection = item
                    } label: {
                        Label(item.title, systemImage: item.symbol)
                            .font(.body.weight(isSelected ? .semibold : .regular))
                            .foregroundStyle(isSelected ? Color.brandGreen : Color.primary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 9)
                            .background(
                                isSelected ? Color.brandGreenSoft : Color.clear,
                                in: .rect(cornerRadius: 10, style: .continuous)
                            )
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
            .padding(.horizontal, 12)

            Spacer(minLength: 0)

            if let location = viewModel.location {
                Button {
                    isChangingLocation = true
                } label: {
                    Label(Self.shortName(location), systemImage: "mappin.and.ellipse")
                        .lineLimit(1)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(.quaternary.opacity(0.6), in: .rect(cornerRadius: 10))
                }
                .buttonStyle(.plain)
                .padding(12)
                .help("Konumu değiştir")
            }
        }
    }

    // MARK: - Detail

    @ViewBuilder
    private var detail: some View {
        switch selection ?? .times {
        case .times:
            timesPage
        case .notifications:
            settingsPage("Bildirimler") { NotificationSettingsPane() }
        case .lock:
            settingsPage("Namaz Kilidi") { LockSettingsPane() }
        case .settings:
            settingsPage("Ayarlar") { AppSettingsPane() }
        }
    }

    private func settingsPage<Content: View>(_ title: LocalizedStringResource, @ViewBuilder content: () -> Content) -> some View {
        content()
            .scrollContentBackground(.hidden)
            .navigationTitle(title)
    }

    private var timesPage: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                TimelineView(.periodic(from: .now, by: 1)) { context in
                    NextPrayerCard(viewModel: viewModel, now: context.date)
                }

                todaySection

                if viewModel.days.count > 1 {
                    upcomingSection
                }

                if let error = viewModel.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.orange)
                }
            }
            .padding(24)
        }
        .toolbar(removing: .title)
        .navigationTitle("Vakitler")
    }

    private var header: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                if let location = viewModel.location {
                    Text(Self.title(location))
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.brandGreen)
                }
                if let today = viewModel.today {
                    Text(today.longDate)
                        .font(.title3)
                        .foregroundStyle(.secondary)
                    Text(today.longHijriDate)
                        .font(.callout)
                        .foregroundStyle(.tertiary)
                }
            }

            Spacer()

            HStack(spacing: 8) {
                Button {
                    Task { await viewModel.forceRefresh() }
                } label: {
                    if viewModel.isRefreshing {
                        ProgressView().controlSize(.small)
                    } else {
                        Image(systemName: "arrow.clockwise")
                    }
                }
                .disabled(viewModel.isRefreshing)
                .help("Vakitleri yenile")

                if let location = viewModel.location {
                    Button {
                        isChangingLocation = true
                    } label: {
                        Label(Self.shortName(location), systemImage: "mappin.and.ellipse")
                        Image(systemName: "chevron.down")
                            .font(.caption)
                    }
                    .help("Konumu değiştir")
                }

                Button {
                    selection = .settings
                } label: {
                    Image(systemName: "gearshape")
                }
                .help("Ayarlar")
            }
            .buttonStyle(.bordered)
            .controlSize(.large)
        }
    }

    private var todaySection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Bugünün Vakitleri")

            TimelineView(.periodic(from: .now, by: 1)) { context in
                let nextID = viewModel.nextMarker(now: context.date)?.id
                let markers = viewModel.todayMarkers()
                card {
                    ForEach(markers) { marker in
                        PrayerRowView(marker: marker, isActive: marker.id == nextID, badge: "Sıradaki")
                        if marker.id != markers.last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
    }

    private var upcomingSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            sectionTitle("Yaklaşan Günler")

            card {
                let upcoming = Array(viewModel.days.dropFirst())
                ForEach(upcoming) { day in
                    UpcomingDayRow(day: day)
                    if day.dayID != upcoming.last?.dayID {
                        Divider()
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    private func sectionTitle(_ text: LocalizedStringResource) -> some View {
        Text(String(localized: text).localizedUppercase)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.secondary)
            .tracking(1)
    }

    /// White (dark: raised grey) rounded card with a hairline border.
    private func card<Content: View>(@ViewBuilder content: () -> Content) -> some View {
        VStack(spacing: 0) { content() }
            .background(Color.cardSurface)
            .clipShape(.rect(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(.separator)
            }
    }

    private static func capitalized(_ text: String) -> String {
        text.capitalized(with: Locale(identifier: "tr_TR"))
    }

    /// "İstanbul · Üsküdar"
    private static func title(_ location: SelectedLocation) -> String {
        "\(capitalized(location.cityName)) · \(capitalized(location.districtName))"
    }

    /// "İstanbul, Üsküdar"
    private static func shortName(_ location: SelectedLocation) -> String {
        "\(capitalized(location.cityName)), \(capitalized(location.districtName))"
    }
}

/// Compact one-line summary for a future day in the upcoming list.
private struct UpcomingDayRow: View {
    let day: PrayerDay

    var body: some View {
        HStack {
            Text(day.longDate)
                .lineLimit(1)
            Spacer()
            HStack(spacing: 18) {
                timeColumn(Prayer.imsak.displayName, day.imsak)
                timeColumn(Prayer.ogle.displayName, day.ogle)
                timeColumn(Prayer.aksam.displayName, day.aksam)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }

    private func timeColumn(_ label: String, _ time: String) -> some View {
        VStack(spacing: 1) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(.tertiary)
            Text(time)
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}

#if DEBUG
#Preview {
    PrayerTimesView()
        .previewEnvironment()
        .frame(width: 960, height: 700)
}
#endif
