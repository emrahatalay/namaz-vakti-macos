//
//  PrayerRowView.swift
//  NamazVakti
//
//  A single prayer marker row: symbol, name and time. The currently active
//  interval is highlighted.
//

import SwiftUI

struct PrayerRowView: View {
    let marker: PrayerMarker
    let isActive: Bool

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: marker.prayer.symbolName)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(isActive ? AnyShapeStyle(.tint) : AnyShapeStyle(.secondary))
                .frame(width: 24)

            Text(marker.prayer.displayName)
                .font(.body)
                .fontWeight(isActive ? .semibold : .regular)

            Spacer()

            Text(PrayerDateFormatters.clock.string(from: marker.date))
                .font(.body.monospacedDigit())
                .fontWeight(isActive ? .semibold : .regular)
                .foregroundStyle(isActive ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
        .background {
            if isActive {
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(.tint.opacity(0.12))
            }
        }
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
