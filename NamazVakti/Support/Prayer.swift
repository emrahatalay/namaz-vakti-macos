//
//  Prayer.swift
//  NamazVakti
//
//  The six daily time markers reported by the API. `gunes` (sunrise) is shown
//  for information but is not a prayer, so its notification is off by default.
//

import Foundation

/// A single daily time marker. Order matches the natural progression of a day.
enum Prayer: String, CaseIterable, Identifiable {
    case imsak
    case gunes
    case ogle
    case ikindi
    case aksam
    case yatsi

    var id: String { rawValue }

    /// Turkish display name.
    var displayName: String {
        switch self {
        case .imsak: return "İmsak"
        case .gunes: return "Güneş"
        case .ogle: return "Öğle"
        case .ikindi: return "İkindi"
        case .aksam: return "Akşam"
        case .yatsi: return "Yatsı"
        }
    }

    /// SF Symbol representing the marker.
    var symbolName: String {
        switch self {
        case .imsak: return "moon.stars.fill"
        case .gunes: return "sunrise.fill"
        case .ogle: return "sun.max.fill"
        case .ikindi: return "sun.and.horizon.fill"
        case .aksam: return "sunset.fill"
        case .yatsi: return "moon.fill"
        }
    }

    /// Whether notifications for this marker are on by default. Sunrise is
    /// informational, so it starts off; the user can enable it in Settings.
    var notifiesByDefault: Bool {
        self != .gunes
    }
}
