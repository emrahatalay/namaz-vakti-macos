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
        case .hanafi: return String(localized: "Hanefi", comment: "Hanafi school of Islamic law")
        case .shafii: return String(localized: "Şâfiî", comment: "Shafi'i school of Islamic law")
        case .maliki: return String(localized: "Mâlikî", comment: "Maliki school of Islamic law")
        case .hanbali: return String(localized: "Hanbelî", comment: "Hanbali school of Islamic law")
        }
    }

    /// Short note on what the displayed numbers include.
    var note: String {
        switch self {
        case .hanafi:
            return String(localized: "Diyanet'in öğrettiği şekilde, sünnetlerin tamamı gösterilir.", comment: "Note under the Hanafi school choice. Diyanet is the Turkish Presidency of Religious Affairs; sunnah are the recommended prayers.")
        case .shafii, .hanbali:
            return String(localized: "Müekked (kuvvetli) sünnetler gösterilir. İkindi ve yatsının öncesindeki sünnetler müekked değildir; vitir en az 1 rekâttır, burada 3 gösterilir.", comment: "Note under the Shafi'i and Hanbali school choice. Muakkad means emphasised sunnah prayers; witr is the odd-numbered night prayer; rakat is one unit of prayer.")
        case .maliki:
            return String(localized: "Sabahın sünneti ve vitir dışında belirli müekked sünnet yoktur; diğer nafileler müstehaptır. Vitir burada 3 rekât (şef' 2 + vitir 1) gösterilir.", comment: "Note under the Maliki school choice. Witr is the odd-numbered night prayer; rakat is one unit of prayer.")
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

    /// Localized display name.
    var displayName: String {
        switch self {
        case .imsak: return String(localized: "İmsak", comment: "Prayer time name: dawn / start of fasting (Fajr)")
        case .gunes: return String(localized: "Güneş", comment: "Prayer time name: sunrise")
        case .ogle: return String(localized: "Öğle", comment: "Prayer time name: noon prayer (Dhuhr)")
        case .ikindi: return String(localized: "İkindi", comment: "Prayer time name: afternoon prayer (Asr)")
        case .aksam: return String(localized: "Akşam", comment: "Prayer time name: sunset prayer (Maghrib)")
        case .yatsi: return String(localized: "Yatsı", comment: "Prayer time name: night prayer (Isha)")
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
        if sunnahBefore > 0 { result.append((sunnahBefore, String(localized: "Sünnet", comment: "Label under a rakat count: recommended (sunnah) prayer"), false)) }
        result.append((fard, String(localized: "Farz", comment: "Label under a rakat count: obligatory (fard) prayer"), true))
        if sunnahAfter > 0 { result.append((sunnahAfter, String(localized: "Sünnet", comment: "Label under a rakat count: recommended (sunnah) prayer"), false)) }
        if witr > 0 { result.append((witr, String(localized: "Vitir", comment: "Label under a rakat count: witr, the odd-numbered night prayer"), false)) }
        return result
    }
}
