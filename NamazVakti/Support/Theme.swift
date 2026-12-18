//
//  Theme.swift
//  NamazVakti
//
//  Brand colours (deep green, gold, cream) and the decorative mosque shapes
//  used by the hero card and the sidebar logo. Colours adapt to light/dark.
//

import SwiftUI
import AppKit

extension Color {
    /// Colour that resolves differently for light and dark appearance.
    private static func dynamic(light: UInt32, dark: UInt32) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            return NSColor(hex: isDark ? dark : light)
        })
    }

    /// Accent used for selection, badges and highlights.
    static let brandGreen = dynamic(light: 0x1F6B45, dark: 0x4FB27F)
    /// Soft tint behind highlighted rows.
    static let brandGreenSoft = dynamic(light: 0xE3EEDC, dark: 0x24382C)
    /// Gold used for captions and the progress ring on the hero card.
    static let brandGold = Color(nsColor: NSColor(hex: 0xE9CB8C))
    /// Warm window background (light mode only; dark uses the system colour).
    static let creamBackground = dynamic(light: 0xFAF6EE, dark: 0x1E1E1E)
    /// Card surface on top of the window background.
    static let cardSurface = dynamic(light: 0xFFFFFF, dark: 0x2A2A2A)
}

extension NSColor {
    convenience init(hex: UInt32) {
        self.init(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - Decorative shapes

/// Simple mosque skyline: central dome, two flanking half-domes, two minarets.
struct MosqueSilhouette: Shape {
    func path(in rect: CGRect) -> Path {
        let w = rect.width, h = rect.height
        func x(_ f: CGFloat) -> CGFloat { rect.minX + w * f }
        func y(_ f: CGFloat) -> CGFloat { rect.minY + h * f }

        var path = Path()

        // Ground and prayer hall.
        path.addRect(CGRect(x: x(0), y: y(0.88), width: w, height: h * 0.12))
        path.addRect(CGRect(x: x(0.28), y: y(0.58), width: w * 0.44, height: h * 0.32))

        // Central dome with a small finial.
        path.addArc(
            center: CGPoint(x: x(0.5), y: y(0.58)),
            radius: w * 0.2,
            startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false
        )
        path.addRect(CGRect(x: x(0.495), y: y(0.58) - w * 0.2 - h * 0.1, width: w * 0.01, height: h * 0.1))

        // Side half-domes.
        for centerX in [0.3, 0.7] as [CGFloat] {
            path.addArc(
                center: CGPoint(x: x(centerX), y: y(0.7)),
                radius: w * 0.09,
                startAngle: .degrees(180), endAngle: .degrees(0), clockwise: false
            )
        }

        // Minarets: shaft, balcony, pointed cap.
        for centerX in [0.12, 0.88] as [CGFloat] {
            let half = w * 0.022
            path.addRect(CGRect(x: x(centerX) - half, y: y(0.3), width: half * 2, height: h * 0.6))
            path.addRect(CGRect(x: x(centerX) - half * 1.8, y: y(0.34), width: half * 3.6, height: h * 0.03))
            path.move(to: CGPoint(x: x(centerX) - half * 1.3, y: y(0.3)))
            path.addLine(to: CGPoint(x: x(centerX), y: y(0.08)))
            path.addLine(to: CGPoint(x: x(centerX) + half * 1.3, y: y(0.3)))
            path.closeSubpath()
        }
        return path
    }
}

/// Pointed (ogee) arch outline.
struct OgeeArch: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let w = rect.width, h = rect.height
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.minX, y: rect.minY + h * 0.55))
        path.addCurve(
            to: CGPoint(x: rect.midX, y: rect.minY),
            control1: CGPoint(x: rect.minX, y: rect.minY + h * 0.2),
            control2: CGPoint(x: rect.midX - w * 0.12, y: rect.minY + h * 0.2)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + h * 0.55),
            control1: CGPoint(x: rect.midX + w * 0.12, y: rect.minY + h * 0.2),
            control2: CGPoint(x: rect.maxX, y: rect.minY + h * 0.2)
        )
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        return path
    }
}

/// App logo: green rounded square with a gold crescent and mosque.
struct AppLogoView: View {
    var size: CGFloat = 76

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                .fill(LinearGradient(
                    colors: [Color(nsColor: NSColor(hex: 0x1B5A3C)), Color(nsColor: NSColor(hex: 0x0F3D2A))],
                    startPoint: .top, endPoint: .bottom
                ))
            Image(systemName: "moon.fill")
                .font(.system(size: size * 0.22))
                .foregroundStyle(Color.brandGold)
                .offset(x: -size * 0.02, y: -size * 0.24)
            MosqueSilhouette()
                .fill(Color.brandGold)
                .frame(width: size * 0.62, height: size * 0.46)
                .offset(y: size * 0.14)
        }
        .frame(width: size, height: size)
        .shadow(color: .black.opacity(0.15), radius: 4, y: 2)
        .accessibilityHidden(true)
    }
}
