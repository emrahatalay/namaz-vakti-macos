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
//  Updates are therefore driven by `PrayerTimesViewModel.menuBarBucket`, which
//  a background ticker mutates only when the colour actually changes.
//

import SwiftUI
import AppKit

struct MenuBarLabelView: View {
    @Environment(PrayerTimesViewModel.self) private var viewModel

    var body: some View {
        Image(nsImage: MenuBarIconCache.shared.icon(bucket: viewModel.menuBarBucket))
    }
}

/// Builds and caches the tinted menu bar symbol, one instance per colour step.
final class MenuBarIconCache {
    static let shared = MenuBarIconCache()

    /// Number of discrete colour steps between green and red.
    static let steps = 20

    private var cache: [Int: NSImage] = [:]

    private init() {}

    func icon(bucket: Int) -> NSImage {
        let clamped = min(Self.steps, max(0, bucket))
        if let cached = cache[clamped] { return cached }

        let color = NSColor(Color.urgency(progress: Double(clamped) / Double(Self.steps)))
        let image = Self.makeIcon(color: color)
        cache[clamped] = image
        return image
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
