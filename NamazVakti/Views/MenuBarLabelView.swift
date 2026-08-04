//
//  MenuBarLabelView.swift
//  NamazVakti
//
//  The menu bar icon. It is icon-only, but its colour shifts from green to red
//  as the next prayer time approaches.
//
//  IMPORTANT — two hard-won constraints for MenuBarExtra labels:
//  1. No TimelineView here: the status-item host runs `requestUpdate(after:)`
//     immediately instead of after the delay, which locks the app in an
//     endless update loop at launch (found via `sample`).
//  2. The NSImage must be a cached, stable instance per colour step so SwiftUI
//     sees "no change" between evaluations.
//  Updates are therefore driven by `PrayerTimesViewModel.menuBarIconState`,
//  which a background ticker mutates only when the icon actually changes.
//

import SwiftUI
import AppKit

struct MenuBarLabelView: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel

    var body: some View {
        Image(nsImage: MenuBarIconCache.shared.icon(state: viewModel.menuBarIconState))
    }
}

/// Everything that determines how the menu bar icon is drawn: the urgency
/// colour step plus the blink fade phase. Doubles as the icon cache key.
struct MenuBarIconState: Hashable {
    /// Colour step, 0...MenuBarIconCache.steps (green → red).
    var bucket: Int
    /// Fade phase, 0..<MenuBarIconCache.blinkPhases; 0 is fully opaque.
    var blinkPhase: Int
}

/// Builds and caches the tinted menu bar symbol, one instance per state.
final class MenuBarIconCache {
    static let shared = MenuBarIconCache()

    /// Number of discrete colour steps between green and red.
    static let steps = 20

    /// Number of opacity phases in one blink cycle (cosine fade out and back).
    static let blinkPhases = 8

    private var cache: [MenuBarIconState: NSImage] = [:]

    private init() {}

    func icon(state: MenuBarIconState) -> NSImage {
        let clamped = MenuBarIconState(
            bucket: min(Self.steps, max(0, state.bucket)),
            blinkPhase: min(Self.blinkPhases - 1, max(0, state.blinkPhase))
        )
        if let cached = cache[clamped] { return cached }

        let color = NSColor(Color.urgency(progress: Double(clamped.bucket) / Double(Self.steps)))
            .withAlphaComponent(Self.alpha(forPhase: clamped.blinkPhase))
        let image = Self.makeIcon(color: color)
        cache[clamped] = image
        return image
    }

    func icon(bucket: Int) -> NSImage {
        icon(state: MenuBarIconState(bucket: bucket, blinkPhase: 0))
    }

    /// Cosine fade: phase 0 is fully opaque, mid-cycle dims to 20 %.
    private static func alpha(forPhase phase: Int) -> CGFloat {
        let minAlpha: CGFloat = 0.2
        let angle = 2 * CGFloat.pi * CGFloat(phase) / CGFloat(blinkPhases)
        return minAlpha + (1 - minAlpha) * (0.5 + 0.5 * cos(angle))
    }

    private static func makeIcon(color: NSColor) -> NSImage {
        let configuration = NSImage.SymbolConfiguration(pointSize: 15, weight: .semibold)
            .applying(NSImage.SymbolConfiguration(paletteColors: [color]))

        let image = NSImage(systemSymbolName: "moon.stars.fill", accessibilityDescription: "Namaz Vakti")?
            .withSymbolConfiguration(configuration)
        image?.isTemplate = false
        return image ?? NSImage()
    }
}

#if DEBUG
#Preview("Simge") {
    MenuBarLabelView()
        .previewEnvironment()
        .padding()
}

#Preview("Renk Geçişi (yeşil → kırmızı)") {
    MenuBarIconScalePreview()
}

#Preview("Yanıp Sönme (45 dk uyarısı)") {
    MenuBarIconBlinkPreview()
}

/// Interactive preview of the blink alert. The slider simulates the time
/// remaining to the next prayer; the icon pulses with the exact fade phases
/// and cycle speed the real ticker would use, so dragging towards 0 shows the
/// pulse getting faster.
private struct MenuBarIconBlinkPreview: View {
    @State private var remainingMinutes: Double = 45

    var body: some View {
        let remaining = remainingMinutes * 60
        let period = PrayerTimesViewModel.blinkPeriod(remaining: remaining)
        let stepInterval = period / Double(MenuBarIconCache.blinkPhases)
        // Colour as the ticker would show it near the end of a 3-hour interval.
        let progress = 1 - remaining / (3 * 60 * 60)
        let bucket = min(MenuBarIconCache.steps, max(0, Int(progress * Double(MenuBarIconCache.steps))))

        VStack(spacing: 16) {
            TimelineView(.periodic(from: .now, by: stepInterval)) { context in
                let phase = Int(context.date.timeIntervalSinceReferenceDate / stepInterval)
                    % MenuBarIconCache.blinkPhases
                Image(nsImage: MenuBarIconCache.shared.icon(
                    state: MenuBarIconState(bucket: bucket, blinkPhase: phase)
                ))
                .scaleEffect(2)
                .frame(width: 44, height: 44)
            }

            VStack(spacing: 4) {
                Slider(value: $remainingMinutes, in: 1...45) {
                    Text("Kalan süre")
                }
                Text("Kalan süre: \(Int(remainingMinutes)) dk · döngü \(period, specifier: "%.1f") sn")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(width: 280)
    }
}

/// Renders the urgency colour scale of the menu bar icon for previews.
private struct MenuBarIconScalePreview: View {
    private let buckets = [0, 5, 10, 15, 20]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(buckets, id: \.self) { bucket in
                VStack(spacing: 4) {
                    Image(nsImage: MenuBarIconCache.shared.icon(bucket: bucket))
                    Text("\(bucket * 100 / MenuBarIconCache.steps)%")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
    }
}
#endif
