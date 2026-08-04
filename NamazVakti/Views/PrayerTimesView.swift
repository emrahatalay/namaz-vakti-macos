//
//  PrayerTimesView.swift
//  NamazVakti
//
//  Main desktop window: location header, the next-prayer hero card, today's
//  markers, and a scrollable monthly list. Live values are driven by
//  `TimelineView`.
//

import SwiftUI

struct PrayerTimesView: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel
    @State private var isChangingLocation = false
    @State private var isShowingSettings = false

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header

                TimelineView(.periodic(from: .now, by: 1)) { context in
                    NextPrayerCard(viewModel: viewModel, now: context.date)
                }

                todaySection

                if viewModel.days.count > 1 {
                    monthlySection
                }

                if let error = viewModel.errorMessage {
                    Label(error, systemImage: "exclamationmark.triangle.fill")
                        .font(.callout)
                        .foregroundStyle(.orange)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(20)
        }
        .frame(minWidth: 380, minHeight: 600)
        .navigationTitle("Namaz Vakti")
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    Task { await viewModel.forceRefresh() }
                } label: {
                    Label("Yenile", systemImage: "arrow.clockwise")
                }
                .disabled(viewModel.isRefreshing)
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isChangingLocation = true
                } label: {
                    Label("Konumu Değiştir", systemImage: "location")
                }
            }
            ToolbarItem(placement: .primaryAction) {
                Button {
                    isShowingSettings = true
                } label: {
                    Label("Ayarlar", systemImage: "gearshape")
                }
            }
        }
        .overlay(alignment: .top) {
            if viewModel.isRefreshing {
                ProgressView()
                    .controlSize(.small)
                    .padding(8)
                    .glassEffect(in: .capsule)
                    .padding(.top, 8)
            }
        }
        .sheet(isPresented: $isChangingLocation) {
            LocationPickerView(isChange: true) { isChangingLocation = false }
                .padding()
        }
        .sheet(isPresented: $isShowingSettings) {
            SettingsView { isChangingLocation = true }
        }
        .task { await viewModel.load() }
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 4) {
            if let location = viewModel.location {
                Text(location.displayName)
                    .font(.title3.weight(.semibold))
            }
            if let today = viewModel.today {
                Text(today.miladiUzun)
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Text(today.hicriUzun)
                    .font(.caption)
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var todaySection: some View {
        TimelineView(.periodic(from: .now, by: 60)) { context in
            let active = viewModel.activePrayer(now: context.date)
            VStack(alignment: .leading, spacing: 4) {
                Text("BUGÜN")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .tracking(1.5)
                    .padding(.horizontal, 12)

                VStack(spacing: 2) {
                    ForEach(viewModel.todayMarkers()) { marker in
                        PrayerRowView(marker: marker, isActive: marker.prayer == active)
                    }
                }
                .padding(6)
                .glassEffect(in: .rect(cornerRadius: 18))
            }
        }
    }

    private var monthlySection: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("YAKLAŞAN GÜNLER")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .tracking(1.5)
                .padding(.horizontal, 12)

            VStack(spacing: 0) {
                ForEach(viewModel.days.dropFirst()) { day in
                    MonthlyRowView(day: day)
                    if day.dayID != viewModel.days.last?.dayID {
                        Divider().padding(.leading, 12)
                    }
                }
            }
            .padding(.vertical, 6)
            .glassEffect(in: .rect(cornerRadius: 18))
        }
    }
}

/// Compact one-line summary for a future day in the monthly list.
private struct MonthlyRowView: View {
    let day: PrayerDay

    var body: some View {
        HStack {
            Text(day.miladiUzun)
                .font(.callout)
                .lineLimit(1)
            Spacer()
            HStack(spacing: 10) {
                timePill("İmsak", day.imsak)
                timePill("Öğle", day.ogle)
                timePill("Akşam", day.aksam)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    private func timePill(_ label: String, _ time: String) -> some View {
        VStack(spacing: 1) {
            Text(label)
                .font(.system(size: 9))
                .foregroundStyle(.tertiary)
            Text(time)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}

#if DEBUG
#Preview {
    PrayerTimesView()
        .previewEnvironment()
}
#endif
