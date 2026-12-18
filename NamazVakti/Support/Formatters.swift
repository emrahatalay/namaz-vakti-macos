//
//  Formatters.swift
//  NamazVakti
//
//  Centralised date/time parsing for the ezanvakti API, which reports dates as
//  "dd.MM.yyyy" and times as "HH:mm". Times are combined onto their day using
//  the device calendar so the rest of the app can work with `Date` values.
//

import Foundation

enum PrayerDateFormatters {
    /// Parses the API's short ISO day, e.g. "31.07.2026".
    static let apiDay: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.dateFormat = "dd.MM.yyyy"
        return formatter
    }()

    /// User-facing time, e.g. "17:10".
    static let clock: DateFormatter = {
        let formatter = DateFormatter()
        // Prayer times are conventionally shown in 24-hour notation in every language.
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "HH:mm"
        return formatter
    }()

    /// Parses an API day string into a `Date` anchored at the start of that day.
    static func day(from apiString: String) -> Date? {
        apiDay.date(from: apiString)
    }

    /// Combines a day with an "HH:mm" time into an absolute `Date` in the
    /// device's current calendar/time zone.
    static func combine(day: Date, time hhmm: String) -> Date? {
        let parts = hhmm.split(separator: ":")
        guard parts.count == 2,
              let hour = Int(parts[0]),
              let minute = Int(parts[1]) else { return nil }

        var components = Calendar.current.dateComponents([.year, .month, .day], from: day)
        components.hour = hour
        components.minute = minute
        return Calendar.current.date(from: components)
    }
}
