//
//  PrayerDay.swift
//  NamazVakti
//
//  SwiftData model: one cached day of prayer times for a district. Uniqueness
//  is enforced by `dayID` (districtID + yyyy-MM-dd) so imports can upsert.
//

import Foundation
import SwiftData

@Model
final class PrayerDay {
    /// Unique key: "{districtID}-{yyyy-MM-dd}".
    @Attribute(.unique) var dayID: String

    /// Start-of-day date this record describes.
    var date: Date

    /// District this record belongs to.
    var districtID: String

    /// Long Hijri date string, e.g. "17 Safer 1448".
    var hicriUzun: String

    /// Long Gregorian date string, e.g. "31 Temmuz 2026 Cuma".
    var miladiUzun: String

    // Raw "HH:mm" times.
    var imsak: String
    var gunes: String
    var ogle: String
    var ikindi: String
    var aksam: String
    var yatsi: String

    init(
        dayID: String,
        date: Date,
        districtID: String,
        hicriUzun: String,
        miladiUzun: String,
        imsak: String,
        gunes: String,
        ogle: String,
        ikindi: String,
        aksam: String,
        yatsi: String
    ) {
        self.dayID = dayID
        self.date = date
        self.districtID = districtID
        self.hicriUzun = hicriUzun
        self.miladiUzun = miladiUzun
        self.imsak = imsak
        self.gunes = gunes
        self.ogle = ogle
        self.ikindi = ikindi
        self.aksam = aksam
        self.yatsi = yatsi
    }
}

extension PrayerDay {
    /// Builds the unique key for a district/day pair.
    static func makeID(districtID: String, date: Date) -> String {
        let day = ISO8601DateFormatter.dayOnly.string(from: date)
        return "\(districtID)-\(day)"
    }

    /// Long Gregorian date in the user's language, e.g. "31 Temmuz 2026 Cuma"
    /// / "Friday, 31 July 2026".
    var longDate: String {
        date.formatted(.dateTime.weekday(.wide).day().month(.wide).year())
    }

    /// Long Hijri date in the user's language. The API only returns Turkish
    /// text, so Turkish shows it as is; other languages re-render it from the
    /// parsed day/month/year using localized Islamic month names.
    var longHijriDate: String {
        HijriDateText.localized(from: hicriUzun)
    }

    /// The raw "HH:mm" string for a given marker.
    func rawTime(for prayer: Prayer) -> String {
        switch prayer {
        case .imsak: return imsak
        case .gunes: return gunes
        case .ogle: return ogle
        case .ikindi: return ikindi
        case .aksam: return aksam
        case .yatsi: return yatsi
        }
    }

    /// Absolute `Date` for a marker, combining this day with its "HH:mm" time.
    func time(for prayer: Prayer) -> Date? {
        PrayerDateFormatters.combine(day: date, time: rawTime(for: prayer))
    }
}

extension ISO8601DateFormatter {
    /// Formats just the calendar day (yyyy-MM-dd) for stable IDs.
    static let dayOnly: ISO8601DateFormatter = {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withFullDate]
        return formatter
    }()
}
