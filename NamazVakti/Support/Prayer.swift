//
//  Prayer.swift
//  NamazVakti
//
//  The six daily time markers reported by the API. `gunes` (sunrise) is shown
//  for information but is not a prayer, so its notification is off by default.
//

import Foundation

/// School of Islamic law, used to choose the rak'at counts shown on the lock screen.
enum Madhhab: String, CaseIterable, Identifiable {
    case hanafi
    case shafii
    case maliki
    case hanbali

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .hanafi: return "Hanefi"
        case .shafii: return "Şâfiî"
        case .maliki: return "Mâlikî"
        case .hanbali: return "Hanbelî"
        }
    }

    /// Short note on what the displayed numbers include.
    var note: String {
        switch self {
        case .hanafi:
            return "Diyanet'in öğrettiği şekilde, sünnetlerin tamamı gösterilir."
        case .shafii, .hanbali:
            return "Müekked (kuvvetli) sünnetler gösterilir. İkindi ve yatsının öncesindeki sünnetler müekked değildir; vitir en az 1 rekâttır, burada 3 gösterilir."
        case .maliki:
            return "Sabahın sünneti ve vitir dışında belirli müekked sünnet yoktur; diğer nafileler müstehaptır. Vitir burada 3 rekât (şef' 2 + vitir 1) gösterilir."
        }
    }
}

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

    /// Rak'at counts in the order they are performed, per school of law.
    /// Nil for sunrise, which is not a prayer time. Hanafi follows the
    /// Diyanet's teaching; the other schools list the emphasised (mu'akkad)
    /// sunnah prayers only.
    func rakatPlan(for madhhab: Madhhab) -> RakatPlan? {
        switch madhhab {
        case .hanafi:
            switch self {
            case .imsak: return RakatPlan(sunnahBefore: 2, fard: 2, sunnahAfter: 0, witr: 0)
            case .gunes: return nil
            case .ogle: return RakatPlan(sunnahBefore: 4, fard: 4, sunnahAfter: 2, witr: 0)
            case .ikindi: return RakatPlan(sunnahBefore: 4, fard: 4, sunnahAfter: 0, witr: 0)
            case .aksam: return RakatPlan(sunnahBefore: 0, fard: 3, sunnahAfter: 2, witr: 0)
            case .yatsi: return RakatPlan(sunnahBefore: 4, fard: 4, sunnahAfter: 2, witr: 3)
            }
        case .shafii, .hanbali:
            switch self {
            case .imsak: return RakatPlan(sunnahBefore: 2, fard: 2, sunnahAfter: 0, witr: 0)
            case .gunes: return nil
            case .ogle: return RakatPlan(sunnahBefore: 2, fard: 4, sunnahAfter: 2, witr: 0)
            case .ikindi: return RakatPlan(sunnahBefore: 0, fard: 4, sunnahAfter: 0, witr: 0)
            case .aksam: return RakatPlan(sunnahBefore: 0, fard: 3, sunnahAfter: 2, witr: 0)
            case .yatsi: return RakatPlan(sunnahBefore: 0, fard: 4, sunnahAfter: 2, witr: 3)
            }
        case .maliki:
            switch self {
            case .imsak: return RakatPlan(sunnahBefore: 2, fard: 2, sunnahAfter: 0, witr: 0)
            case .gunes: return nil
            case .ogle: return RakatPlan(sunnahBefore: 0, fard: 4, sunnahAfter: 0, witr: 0)
            case .ikindi: return RakatPlan(sunnahBefore: 0, fard: 4, sunnahAfter: 0, witr: 0)
            case .aksam: return RakatPlan(sunnahBefore: 0, fard: 3, sunnahAfter: 0, witr: 0)
            case .yatsi: return RakatPlan(sunnahBefore: 0, fard: 4, sunnahAfter: 0, witr: 3)
            }
        }
    }

    /// Whether notifications for this marker are on by default. Sunrise is
    /// informational, so it starts off; the user can enable it in Settings.
    var notifiesByDefault: Bool {
        self != .gunes
    }
}

/// How many rak'at of each kind a prayer consists of, in performing order.
struct RakatPlan: Equatable {
    /// Sunnah performed before the fard.
    let sunnahBefore: Int
    let fard: Int
    /// Sunnah performed after the fard.
    let sunnahAfter: Int
    /// Witr (wajib), performed after the night prayer only.
    let witr: Int

    /// Ordered steps for display, skipping the ones that do not apply.
    var steps: [(count: Int, name: String, isFard: Bool)] {
        var result: [(Int, String, Bool)] = []
        if sunnahBefore > 0 { result.append((sunnahBefore, "Sünnet", false)) }
        result.append((fard, "Farz", true))
        if sunnahAfter > 0 { result.append((sunnahAfter, "Sünnet", false)) }
        if witr > 0 { result.append((witr, "Vitir", false)) }
        return result
    }
}
