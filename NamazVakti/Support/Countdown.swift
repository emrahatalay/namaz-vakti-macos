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
            return String(format: "%d:%02d:%02d", hours, minutes, seconds)
        }
        return String(format: "%02d:%02d", minutes, seconds)
    }

    /// Human phrasing in Turkish, e.g. "1 sa 23 dk" or "12 dk".
    static func phrase(_ interval: TimeInterval) -> String {
        let total = max(0, Int(interval))
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        if hours > 0 {
            return "\(hours) sa \(minutes) dk"
        }
        if minutes > 0 {
            return "\(minutes) dk"
        }
        return "birazdan"
    }
}
