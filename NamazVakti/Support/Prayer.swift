//
//  Prayer.swift
//  NamazVakti
//
//  The six daily time markers reported by the API. `gunes` (sunrise) is shown
//  for information but is not a prayer, so it never triggers a notification.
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

    /// Whether a notification should fire when this marker begins.
    /// Sunrise is informational only.
    var triggersNotification: Bool {
        self != .gunes
    }
}
