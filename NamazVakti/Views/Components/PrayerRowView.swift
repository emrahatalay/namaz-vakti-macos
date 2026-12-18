//
//  PrayerRowView.swift
//  NamazVakti
//
//  A single prayer marker row: symbol, name and time. The currently active
//  interval is highlighted with the accent colour and a "Şimdi" badge.
//

import SwiftUI

struct PrayerRowView: View {
    let marker: PrayerMarker
    let isActive: Bool
    /// Text of the badge shown on the highlighted row.
    var badge: LocalizedStringResource = "Şimdi"

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: marker.prayer.symbolName)
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: 15, weight: .medium))
                .foregroundStyle(isActive ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .frame(width: 24)

            Text(marker.prayer.displayName)
                .fontWeight(isActive ? .semibold : .regular)

            if isActive {
                Text(badge)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.tint)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(.tint.opacity(0.15), in: .capsule)
            }

            Spacer()

            Text(PrayerDateFormatters.clock.string(from: marker.date))
                .font(.body.monospacedDigit())
                .fontWeight(isActive ? .semibold : .regular)
                .foregroundStyle(isActive ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
        }
        .padding(.vertical, 10)
        .padding(.horizontal, 16)
        .background {
            if isActive {
                Rectangle()
                    .fill(Color.brandGreenSoft)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(Color.brandGreen).frame(width: 4)
                    }
            }
        }
        .accessibilityElement(children: .combine)
    }
}

#if DEBUG
#Preview("Aktif ve Pasif Satırlar") {
    VStack(spacing: 2) {
        PrayerRowView(marker: PreviewData.sampleMarker, isActive: true)
        PrayerRowView(
            marker: PrayerMarker(id: "preview-aksam", prayer: .aksam, date: .now.addingTimeInterval(4 * 3600)),
            isActive: false
        )
    }
    .padding()
    .frame(width: 300)
}
#endif
