//
//  Countdown.swift
//  NamazVakti
//
//  Formats a remaining-time interval for display, e.g. "1:23:45" or "07:12".
//

import Foundation

enum Countdown {
    /// "H:MM:SS" when at least an hour remains, otherwise "MM:SS".
    static func clock(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let seconds = total % 60
        if hours > 0 {
            return "\(hours):" + Self.twoDigits(minutes) + ":" + Self.twoDigits(seconds)
        }
        return Self.twoDigits(minutes) + ":" + Self.twoDigits(seconds)
    }

    private static func twoDigits(_ value: Int) -> String {
        value < 10 ? "0\(value)" : "\(value)"
    }

    /// Localized human phrasing, e.g. "1 sa 23 dk" or "12 dk".
    static func phrase(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        if hours > 0 {
            return String(localized: "\(hours) sa \(minutes) dk", comment: "Remaining time with hours and minutes, abbreviated. First number is hours, second is minutes.")
        }
        if minutes > 0 {
            return String(localized: "\(minutes) dk", comment: "Remaining time in minutes, abbreviated")
        }
        return String(localized: "birazdan", comment: "Remaining time phrase when less than a minute is left, e.g. 'soon'. Used before 'kaldı' style wording, so it must read naturally in 'in a moment' / '%@ left' contexts.")
    }
}
