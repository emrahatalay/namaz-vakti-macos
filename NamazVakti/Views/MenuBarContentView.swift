//
//  MenuBarContentView.swift
//  NamazVakti
//
//  The popover shown when the menu bar icon is clicked: the next prayer with a
//  live countdown, today's markers, and quick actions.
//

import SwiftUI

struct MenuBarContentView: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let location = viewModel.location {
                Text(location.displayName)
                    .font(.headline)
            }

            TimelineView(.periodic(from: .now, by: 1)) { context in
                VStack(alignment: .leading, spacing: 8) {
                    nextView(now: context.date)

                    if viewModel.isBlinking(now: context.date) {
                        Button {
                            viewModel.markPrayed(now: context.date)
                        } label: {
                            Label("Namazı Kıldım", systemImage: "checkmark.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .help("Uyarıyı kapatır; simge yanıp sönmeyi durdurur.")
                    }
                }
            }

            Divider()

            TimelineView(.periodic(from: .now, by: 60)) { context in
                let active = viewModel.activePrayer(now: context.date)
                VStack(spacing: 2) {
                    ForEach(viewModel.todayMarkers()) { marker in
                        PrayerRowView(marker: marker, isActive: marker.prayer == active)
                    }
                }
            }

            if viewModel.todayMarkers().isEmpty {
                Text("Vakit bilgisi yok. Ana pencereden yenileyin.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Divider()

            HStack {
                Button {
                    openWindow(id: NamazVaktiApp.mainWindowID)
                    NSApp.activate(ignoringOtherApps: true)
                } label: {
                    Label("Pencereyi Aç", systemImage: "macwindow")
                }

                Spacer()

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Label("Çıkış", systemImage: "power")
                }
            }
            .buttonStyle(.borderless)
        }
        .padding(16)
        .frame(width: 300)
        .task { await viewModel.load() }
    }

    @ViewBuilder
    private func nextView(now: Date) -> some View {
        if let next = viewModel.nextMarker(now: now), let remaining = viewModel.timeRemaining(now: now) {
            HStack(spacing: 12) {
                Image(systemName: next.prayer.symbolName)
                    .font(.system(size: 28))
                    .foregroundStyle(viewModel.menuBarColor(now: now))
                    .symbolRenderingMode(.hierarchical)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Sıradaki: \(next.prayer.displayName)")
                        .font(.subheadline.weight(.semibold))
                    Text("\(PrayerDateFormatters.clock.string(from: next.date)) · \(Countdown.phrase(remaining)) kaldı")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Spacer()
            }
        } else {
            Text("Sıradaki vakit bulunamadı")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

#if DEBUG
#Preview {
    MenuBarContentView()
        .previewEnvironment()
}
#endif
