//
//  LockScreenView.swift
//  NamazVakti
//
//  The full-screen prayer lock and the one-minute warning banner shown before
//  it. The lock keeps a frosted, translucent backdrop (the desktop shows
//  through, blurred) and centres a glass card: crest, prayer name, countdown
//  ring, unlock time and one verse or hadith at a time. The clock sits on top
//  like the system lock screen.
//

import SwiftUI

// MARK: - Lock screen

/// Full-screen overlay shown on every display while the prayer lock is active.
struct LockScreenView: View {
    let title: String
    /// Which prayer this lock is for; drives the rak'at summary.
    var prayer: Prayer?
    var madhhab: Madhhab = .hanafi
    let start: Date
    let until: Date
    /// Height of the camera housing (notch) on this display, so content stays below it.
    var topInset: CGFloat = 0

    var body: some View {
        ZStack {
            // Frosted glass over whatever is behind the window, with a faint
            // brand-green tint.
            Rectangle().fill(.ultraThickMaterial)
            Color.brandGreen.opacity(0.14)

            // Very faint geometric motif behind the card.
            EightPointStar()
                .stroke(Color.brandGold.opacity(0.07), lineWidth: 1.5)
                .frame(width: 900, height: 900)
            EightPointStar(innerRatio: 0.55)
                .stroke(Color.brandGold.opacity(0.05), lineWidth: 1)
                .rotationEffect(.degrees(22.5))
                .frame(width: 900, height: 900)

            VStack(spacing: 0) {
                clockHeader
                Spacer(minLength: 0)
                card
                Spacer(minLength: 0)
                footer
            }
            .padding(.top, topInset + 28)
            .padding(.bottom, 28)
            .padding(.horizontal, 40)
        }
        .ignoresSafeArea()
        .environment(\.colorScheme, .dark)
    }

    // MARK: Pieces

    /// Current time and date, like the system lock screen.
    private var clockHeader: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(spacing: 2) {
                Text(context.date, format: .dateTime.weekday(.wide).day().month(.wide))
                    .font(.title3.weight(.medium))
                    .foregroundStyle(.secondary)
                Text(context.date, format: .dateTime.hour().minute())
                    .font(.system(size: 52, weight: .light, design: .rounded).monospacedDigit())
                    .foregroundStyle(.primary)
            }
        }
    }

    private var card: some View {
        VStack(spacing: 16) {
            crest

            VStack(spacing: 6) {
                Text(title)
                    .font(.system(size: 34, weight: .semibold, design: .rounded))
                Text("Bilgisayar namaz için kilitlendi")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            countdownRing

            Label {
                Text("Kilit \(Text(until, format: .dateTime.hour().minute())) saatinde açılacak")
            } icon: {
                Image(systemName: "lock.open")
            }
            .font(.callout)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(.white.opacity(0.08), in: .capsule)

            if let plan = prayer?.rakatPlan(for: madhhab) {
                rakatSummary(plan)
            }

            ornament

            QuoteCarousel(since: start)
        }
        .multilineTextAlignment(.center)
        .padding(.horizontal, 48)
        .padding(.vertical, 28)
        .frame(width: 600)
        .background(.regularMaterial, in: .rect(cornerRadius: 36, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 36, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.28), .white.opacity(0.06)],
                        startPoint: .top, endPoint: .bottom
                    )
                )
        }
        .shadow(color: .black.opacity(0.25), radius: 40, y: 16)
    }

    /// Gold ogee arch framing a crescent.
    private var crest: some View {
        ZStack {
            OgeeArch()
                .stroke(Color.brandGold.opacity(0.8), lineWidth: 1.8)
                .frame(width: 58, height: 70)
            Image(systemName: "moon.stars.fill")
                .font(.system(size: 22))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Color.brandGold)
                .offset(y: 8)
        }
        .accessibilityHidden(true)
    }

    private var countdownRing: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let total = max(1, until.timeIntervalSince(start))
            let remaining = max(0, until.timeIntervalSince(context.date))
            ZStack {
                Circle()
                    .stroke(.white.opacity(0.12), lineWidth: 8)
                Circle()
                    .trim(from: 0, to: remaining / total)
                    .stroke(Color.brandGold, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 1), value: remaining)
                VStack(spacing: 2) {
                    Text(timerInterval: Date.now...max(until, .now), countsDown: true)
                        .font(.system(size: 46, weight: .light, design: .rounded).monospacedDigit())
                    Text("kalan süre")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 170, height: 170)
            .accessibilityElement(children: .combine)
        }
    }

    /// Small summary of how many rak'at to pray, in performing order.
    private func rakatSummary(_ plan: RakatPlan) -> some View {
        VStack(spacing: 8) {
            Text("Rekât sayısı · \(madhhab.displayName)")
                .font(.caption.weight(.medium))
                .tracking(1)
                .textCase(.uppercase)
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                let steps = plan.steps
                ForEach(Array(steps.enumerated()), id: \.offset) { index, step in
                    if index > 0 {
                        Image(systemName: "chevron.right")
                            .font(.caption2)
                            .foregroundStyle(.tertiary)
                    }
                    VStack(spacing: 1) {
                        Text("\(step.count)")
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundStyle(step.isFard ? Color.brandGold : .primary)
                        Text(step.name)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .frame(minWidth: 64)
                    .padding(.vertical, 6)
                    .background(
                        step.isFard ? Color.brandGold.opacity(0.14) : Color.white.opacity(0.06),
                        in: .rect(cornerRadius: 10, style: .continuous)
                    )
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(plan.steps.map { String(localized: "\($0.count) rekât \($0.name)", comment: "VoiceOver: rakat count followed by its kind, e.g. '4 rakat obligatory'") }.joined(separator: ", "))
    }

    /// Thin rule with a small diamond in the middle.
    private var ornament: some View {
        HStack(spacing: 10) {
            Rectangle().fill(Color.brandGold.opacity(0.35)).frame(height: 1)
            Image(systemName: "diamond.fill")
                .font(.system(size: 7))
                .foregroundStyle(Color.brandGold)
            Rectangle().fill(Color.brandGold.opacity(0.35)).frame(height: 1)
        }
        .frame(width: 220)
        .accessibilityHidden(true)
    }

    private var footer: some View {
        HStack(spacing: 8) {
            AppLogoView(size: 22)
            Text("Namaz Vakti")
                .font(.callout.weight(.medium))
            Text("·")
            Text("Abdestini al, secdeye var.")
                .font(.callout)
        }
        .foregroundStyle(.secondary)
    }
}

/// Eight-pointed star outline (the classic Islamic geometric motif).
private struct EightPointStar: Shape {
    var innerRatio: CGFloat = 0.72

    func path(in rect: CGRect) -> Path {
        let center = CGPoint(x: rect.midX, y: rect.midY)
        let outer = min(rect.width, rect.height) / 2
        let inner = outer * innerRatio
        var path = Path()
        for index in 0..<16 {
            let radius = index.isMultiple(of: 2) ? outer : inner
            let angle = CGFloat(index) * .pi / 8 - .pi / 2
            let point = CGPoint(x: center.x + radius * cos(angle), y: center.y + radius * sin(angle))
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Quotes

/// A verse or hadith shown on the lock screen.
private struct Quote: Equatable {
    let text: LocalizedStringResource
    let source: LocalizedStringResource

    static let all: [Quote] = [
        Quote(text: "Namaz kıl. Şüphesiz namaz, hayasızlıktan ve kötülükten alıkoyar.", source: "Ankebût Suresi, 45"),
        Quote(text: "Sabır ve namazla Allah'tan yardım dileyin.", source: "Bakara Suresi, 45"),
        Quote(text: "Beni anmak için namaz kıl.", source: "Tâhâ Suresi, 14"),
        Quote(text: "Biliniz ki kalpler ancak Allah'ı anmakla huzur bulur.", source: "Ra'd Suresi, 28"),
        Quote(text: "Namaz, müminler üzerine vakitleri belirlenmiş bir farzdır.", source: "Nisâ Suresi, 103"),
        Quote(text: "Allah'a en sevimli gelen amel, vaktinde kılınan namazdır.", source: "Hadis-i şerif · Buhârî, Müslim")
    ]
}

/// Cycles through the quotes with a soft cross-fade.
private struct QuoteCarousel: View {
    let since: Date
    private let interval: TimeInterval = 12

    var body: some View {
        TimelineView(.periodic(from: .now, by: interval)) { context in
            let index = max(0, Int(context.date.timeIntervalSince(since) / interval)) % Quote.all.count
            let quote = Quote.all[index]
            VStack(spacing: 6) {
                Text("“\(String(localized: quote.text))”")
                    .font(.system(size: 19, design: .serif))
                    .italic()
                    .foregroundStyle(.primary.opacity(0.9))
                Text(String(localized: quote.source))
                    .font(.callout)
                    .foregroundStyle(Color.brandGold)
            }
            .id(index)
            .transition(.opacity)
            .animation(.easeInOut(duration: 1.2), value: index)
        }
    }
}

// MARK: - Warning banner

/// Floating banner announcing that the lock engages in a minute. Opaque
/// enough to be noticed over any window, with an orange accent.
struct LockWarningView: View {
    let title: String
    let lockAt: Date

    var body: some View {
        HStack(spacing: 14) {
            Image(systemName: "lock.badge.clock.fill")
                .font(.system(size: 34))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(.orange)

            VStack(alignment: .leading, spacing: 3) {
                Text("Bilgisayar kilitlenecek")
                    .font(.headline)
                Text("\(title) için. Çalışmanı kaydet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }

            Spacer(minLength: 0)

            Text(timerInterval: Date.now...max(lockAt, .now), countsDown: true)
                .font(.system(size: 28, weight: .semibold, design: .rounded).monospacedDigit())
                .foregroundStyle(.orange)
                .frame(width: 70, alignment: .trailing)
        }
        .padding(18)
        .frame(width: 380, height: 110)
        .background(.regularMaterial, in: .rect(cornerRadius: 22, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(.orange.opacity(0.6), lineWidth: 1.5)
        }
    }
}

#if DEBUG
#Preview("Kilit Ekranı") {
    LockScreenView(
        title: String(localized: "\(Prayer.yatsi.displayName) namazı"),
        prayer: .yatsi,
        start: .now.addingTimeInterval(-60),
        until: .now.addingTimeInterval(14 * 60)
    )
    .frame(width: 1280, height: 800)
}

#Preview("Uyarı") {
    LockWarningView(title: "İkindi namazı", lockAt: .now.addingTimeInterval(60))
        .padding()
}
#endif
