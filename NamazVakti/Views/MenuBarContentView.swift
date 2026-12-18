//
//  MenuBarContentView.swift
//  NamazVakti
//
//  The popover shown when the menu bar icon is clicked: a compact version of
//  the main window (green next-prayer banner, today's prayers) plus quick
//  actions. Shares the brand colours and card style with the main window.
//

import SwiftUI

struct MenuBarContentView: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            TimelineView(.periodic(from: .now, by: 1)) { context in
                VStack(spacing: 10) {
                    nextBanner(now: context.date)

                    if viewModel.isBlinking(now: context.date) {
                        Button {
                            viewModel.markPrayed(now: context.date)
                        } label: {
                            Label("Namazı Kıldım", systemImage: "checkmark.circle.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .controlSize(.large)
                        .help("Uyarıyı kapatır; simge yanıp sönmeyi durdurur.")
                    }
                }
            }

            todayCard

            HStack(spacing: 4) {
                Button {
                    openWindow(id: NamazVaktiApp.mainWindowID)
                    NSApp.activate(ignoringOtherApps: true)
                } label: {
                    Label("Pencere", systemImage: "macwindow")
                }

                SettingsLink {
                    Label("Ayarlar", systemImage: "gearshape")
                }
                .simultaneousGesture(TapGesture().onEnded {
                    NSApp.activate(ignoringOtherApps: true)
                })

                Spacer()

                Button {
                    NSApp.terminate(nil)
                } label: {
                    Label("Çıkış", systemImage: "power")
                }
            }
            .buttonStyle(.borderless)
            .foregroundStyle(Color.brandGreen)
        }
        .padding(16)
        .frame(width: 340)
        .tint(Color.brandGreen)
        .task { await viewModel.load() }
    }

    // MARK: - Pieces

    private var header: some View {
        HStack(spacing: 10) {
            AppLogoView(size: 34)
            VStack(alignment: .leading, spacing: 0) {
                Text("Namaz Vakti")
                    .font(.headline)
                    .foregroundStyle(Color.brandGreen)
                if let location = viewModel.location {
                    Text("\(Self.capitalized(location.cityName)), \(Self.capitalized(location.districtName))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
        }
    }

    /// Compact green banner with the next prayer and countdown.
    @ViewBuilder
    private func nextBanner(now: Date) -> some View {
        if let next = viewModel.nextMarker(now: now), let remaining = viewModel.timeRemaining(now: now) {
            HStack(spacing: 14) {
                Image(systemName: next.prayer.symbolName)
                    .font(.system(size: 26))
                    .foregroundStyle(Color.brandGold)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.12), in: .circle)

                VStack(alignment: .leading, spacing: 1) {
                    Text("SIRADAKİ VAKİT")
                        .font(.caption2.weight(.semibold))
                        .tracking(1.5)
                        .foregroundStyle(Color.brandGold)
                    Text("\(next.prayer.displayName) · \(PrayerDateFormatters.clock.string(from: next.date))")
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)
                    Text("\(Countdown.phrase(remaining)) kaldı")
                        .font(.callout.monospacedDigit())
                        .foregroundStyle(.white.opacity(0.85))
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(
                LinearGradient(
                    colors: [Color(nsColor: NSColor(hex: 0x1B5A3C)), Color(nsColor: NSColor(hex: 0x0F3D2A))],
                    startPoint: .topLeading, endPoint: .bottomTrailing
                ),
                in: .rect(cornerRadius: 16, style: .continuous)
            )
        } else {
            Text("Sıradaki vakit bulunamadı")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(14)
        }
    }

    private var todayCard: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let nextID = viewModel.nextMarker(now: context.date)?.id
            let markers = viewModel.todayMarkers()

            VStack(spacing: 0) {
                if markers.isEmpty {
                    Text("Vakit bilgisi yok. Ana pencereden yenileyin.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(14)
                } else {
                    ForEach(markers) { marker in
                        PrayerRowView(marker: marker, isActive: marker.id == nextID, badge: "Sıradaki")
                        if marker.id != markers.last?.id {
                            Divider()
                        }
                    }
                }
            }
            // Translucent so the popover's native blur shows through.
            .background(Color.cardSurface.opacity(0.45))
            .clipShape(.rect(cornerRadius: 14, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(.separator)
            }
        }
    }

    private static func capitalized(_ text: String) -> String {
        text.capitalized(with: Locale(identifier: "tr_TR"))
    }
}

#if DEBUG
#Preview {
    MenuBarContentView()
        .previewEnvironment()
}
#endif
