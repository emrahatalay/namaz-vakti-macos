//
//  NextPrayerCard.swift
//  NamazVakti
//
//  The hero card on the main window: a deep-green banner with a progress ring
//  through the current interval, the next prayer, its clock time, a live
//  countdown and a mosque illustration.
//

import SwiftUI

struct NextPrayerCard: View {
    let viewModel: PrayerTimesViewModel
    let now: Date

    private let deepGreen = Color(nsColor: NSColor(hex: 0x0F3D2A))
    private let midGreen = Color(nsColor: NSColor(hex: 0x1B5A3C))

    var body: some View {
        ZStack {
            background

            if let next = viewModel.nextMarker(now: now) {
                HStack(spacing: 28) {
                    progressRing(symbol: next.prayer.symbolName)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("SIRADAKİ VAKİT")
                            .font(.subheadline.weight(.semibold))
                            .tracking(2)
                            .foregroundStyle(Color.brandGold)

                        Text(next.prayer.displayName)
                            .font(.system(size: 40, weight: .bold, design: .rounded))
                            .foregroundStyle(.white)

                        Text(PrayerDateFormatters.clock.string(from: next.date))
                            .font(.system(size: 40, weight: .bold, design: .rounded).monospacedDigit())
                            .foregroundStyle(.white)

                        if let remaining = viewModel.timeRemaining(now: now) {
                            Label {
                                Text("\(Countdown.clock(remaining)) kaldı")
                                    .font(.title3.monospacedDigit())
                                    .contentTransition(.numericText())
                            } icon: {
                                Image(systemName: "clock")
                            }
                            .foregroundStyle(.white.opacity(0.9))
                            .padding(.top, 6)
                            .accessibilityLabel("\(Countdown.phrase(remaining)) kaldı")
                        }
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 24)
                .accessibilityElement(children: .combine)
            } else {
                VStack(spacing: 8) {
                    Image(systemName: "clock.badge.questionmark")
                        .font(.system(size: 36))
                    Text("Vakit bilgisi yok")
                        .font(.headline)
                    Text("Verileri yenilemeyi deneyin.")
                        .font(.callout)
                        .opacity(0.8)
                }
                .foregroundStyle(.white)
                .padding(32)
            }
        }
        .frame(maxWidth: .infinity)
        .clipShape(.rect(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 8, y: 3)
    }

    // MARK: - Pieces

    /// Green gradient with a glowing ogee arch and mosque skyline on the right.
    private var background: some View {
        ZStack(alignment: .trailing) {
            LinearGradient(colors: [midGreen, deepGreen], startPoint: .topLeading, endPoint: .bottomTrailing)

            RadialGradient(
                colors: [Color.brandGold.opacity(0.45), .clear],
                center: .bottom, startRadius: 4, endRadius: 170
            )
            .frame(width: 300)
            .offset(x: -30)

            OgeeArch()
                .stroke(Color.brandGold.opacity(0.7), lineWidth: 2.5)
                .frame(width: 190, height: 170)
                .offset(x: -50, y: 10)

            MosqueSilhouette()
                .fill(deepGreen.opacity(0.85))
                .frame(width: 280, height: 110)
                .offset(x: -10)
                .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .accessibilityHidden(true)
    }

    /// Ring showing how far we are through the current interval.
    private func progressRing(symbol: String) -> some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(0.15), lineWidth: 10)
            Circle()
                .trim(from: 0, to: max(0.01, viewModel.progress(now: now)))
                .stroke(Color.brandGold, style: StrokeStyle(lineWidth: 10, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Image(systemName: symbol)
                .font(.system(size: 36, weight: .regular))
                .foregroundStyle(Color.brandGold)
        }
        .frame(width: 116, height: 116)
        .accessibilityHidden(true)
    }
}

#if DEBUG
#Preview("Dolu Kart") {
    @Previewable @State var environment = PreviewEnvironment()
    NextPrayerCard(viewModel: environment.viewModel, now: .now)
        .padding(24)
        .frame(width: 720)
        .task { await environment.viewModel.load() }
}

#Preview("Veri Yok") {
    @Previewable @State var environment = PreviewEnvironment(hasLocation: false)
    NextPrayerCard(viewModel: environment.viewModel, now: .now)
        .padding(24)
        .frame(width: 720)
}
#endif
