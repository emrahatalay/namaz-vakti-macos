//
//  NextPrayerCard.swift
//  NamazVakti
//
//  The hero card on the main window: which prayer is next, its clock time and a
//  live countdown, presented on Liquid Glass.
//

import SwiftUI

struct NextPrayerCard: View {
    let viewModel: PrayerTimesViewModel
    let now: Date

    var body: some View {
        VStack(spacing: 14) {
            if let next = viewModel.nextMarker(now: now) {
                Text("SIRADAKİ VAKİT")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .tracking(1.5)

                Image(systemName: next.prayer.symbolName)
                    .font(.system(size: 40, weight: .semibold))
                    .foregroundStyle(viewModel.menuBarColor(now: now))
                    .symbolRenderingMode(.hierarchical)

                Text(next.prayer.displayName)
                    .font(.system(size: 28, weight: .bold, design: .rounded))

                Text(PrayerDateFormatters.clock.string(from: next.date))
                    .font(.system(size: 20, weight: .medium).monospacedDigit())
                    .foregroundStyle(.secondary)

                if let remaining = viewModel.timeRemaining(now: now) {
                    Text(Countdown.clock(remaining))
                        .font(.system(size: 34, weight: .semibold, design: .rounded).monospacedDigit())
                        .contentTransition(.numericText())
                        .foregroundStyle(viewModel.menuBarColor(now: now))
                    Text("kaldı")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } else {
                Image(systemName: "clock.badge.questionmark")
                    .font(.system(size: 36))
                    .foregroundStyle(.secondary)
                Text("Vakit bilgisi yok")
                    .font(.headline)
                Text("Verileri yenilemeyi deneyin.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(28)
        .frame(maxWidth: .infinity)
        .glassEffect(in: .rect(cornerRadius: 24))
    }
}

#if DEBUG
#Preview("Dolu Kart") {
    @Previewable @State var environment = PreviewEnvironment()
    NextPrayerCard(viewModel: environment.viewModel, now: .now)
        .padding(24)
        .frame(width: 380)
        .task { await environment.viewModel.load() }
}

#Preview("Veri Yok") {
    @Previewable @State var environment = PreviewEnvironment(hasLocation: false)
    NextPrayerCard(viewModel: environment.viewModel, now: .now)
        .padding(24)
        .frame(width: 380)
}
#endif
