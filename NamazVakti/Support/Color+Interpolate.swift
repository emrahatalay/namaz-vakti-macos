//
//  Color+Interpolate.swift
//  NamazVakti
//
//  Helpers for the menu bar icon, whose colour shifts from green to red as the
//  next prayer time approaches.
//

import SwiftUI
import AppKit

extension Color {
    /// Linearly interpolates between two colours in sRGB space.
    /// `fraction` is clamped to 0...1.
    static func interpolate(from start: Color, to end: Color, fraction: Double) -> Color {
        let t = min(max(fraction, 0), 1)
        let a = NSColor(start).usingColorSpace(.sRGB) ?? .green
        let b = NSColor(end).usingColorSpace(.sRGB) ?? .red
        return Color(
            red: Double(a.redComponent + (b.redComponent - a.redComponent) * CGFloat(t)),
            green: Double(a.greenComponent + (b.greenComponent - a.greenComponent) * CGFloat(t)),
            blue: Double(a.blueComponent + (b.blueComponent - a.blueComponent) * CGFloat(t))
        )
    }

    /// Green (calm, plenty of time) → orange → red (time almost up).
    /// `progress` is how far we are through the current interval, 0...1.
    static func urgency(progress: Double) -> Color {
        let t = min(max(progress, 0), 1)
        if t < 0.5 {
            return interpolate(from: .green, to: .orange, fraction: t / 0.5)
        } else {
            return interpolate(from: .orange, to: .red, fraction: (t - 0.5) / 0.5)
        }
    }
}
