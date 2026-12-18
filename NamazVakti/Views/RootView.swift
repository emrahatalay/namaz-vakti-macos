//
//  RootView.swift
//  NamazVakti
//
//  Routes between the one-time location onboarding and the main prayer-times
//  UI based on whether a location has been saved.
//
//  The app lives in the menu bar: while this window is open the app is a
//  regular app (Dock icon visible); when it closes the app switches to the
//  accessory activation policy so the Dock icon disappears but the
//  MenuBarExtra stays.
//

import SwiftUI
import AppKit

struct RootView: View {
    @Environment(LocationStore.self) private var store

    var body: some View {
        Group {
            if store.hasSelection {
                PrayerTimesView()
            } else {
                LocationPickerView()
            }
        }
        .frame(minWidth: 900, minHeight: 640)
        .tint(Color.brandGreen)
        .onAppear {
            NSApp.setActivationPolicy(.regular)
            NSApp.activate(ignoringOtherApps: true)
        }
        .onDisappear {
            NSApp.setActivationPolicy(.accessory)
        }
    }
}

#if DEBUG
#Preview("Ana Akış") {
    RootView()
        .previewEnvironment()
}

#Preview("Onboarding (konum seçilmemiş)") {
    RootView()
        .previewEnvironment(hasLocation: false)
}
#endif
