<img src=".github/readme/banner.svg" width="100%" alt="Namaz Vakti: macOS menu bar app for daily prayer times (ezan vakti, salah times, Gebetszeiten). The next prayer, always one glance away.">

# Namaz Vakti: prayer times for the macOS menu bar

**Namaz Vakti** (Prayer Times / Gebetszeiten) is a free, native macOS menu bar app for daily Islamic prayer times (*ezan vakti*, *salah times*): Imsak/Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha. The icon's colour moves from green to red as the next prayer approaches, and it starts to blink when less than 45 minutes are left. One click shows the day's six times and a countdown. Times come from **Diyanet** (Turkish Presidency of Religious Affairs) data via the [ezanvakti.emushaf.net](https://ezanvakti.emushaf.net) API, are cached locally and keep working offline.

> Native macOS, SwiftUI and SwiftData, no third-party dependencies, no tracking, no accounts. Available in **Turkish, English and German**.

## Screenshots

<p align="center">
  <img src=".github/readme/screenshots/main-en-light.png" width="49%" alt="Namaz Vakti main window in English, light appearance: next prayer card, today's prayer times and upcoming days">
  <img src=".github/readme/screenshots/main-de-light.png" width="49%" alt="Namaz Vakti Hauptfenster auf Deutsch: nächste Gebetszeit, heutige Gebetszeiten und kommende Tage">
</p>
<p align="center">
  <img src=".github/readme/screenshots/main-tr-dark.png" width="49%" alt="Namaz Vakti ana pencere, Türkçe, koyu görünüm: sıradaki vakit, bugünün vakitleri ve yaklaşan günler">
  <img src=".github/readme/screenshots/prayer-lock-en.png" width="49%" alt="Prayer lock screen with countdown ring, rak'at counts and a verse">
</p>
<p align="center">
  <img src=".github/readme/screenshots/menu-bar-popover-en.png" width="30%" alt="Menu bar popover showing the next prayer and all six prayer times">
</p>

<sub>Rendered from the app's own SwiftUI views with sample data (Istanbul, Kadıköy). Top row: English and German, light. Bottom row: Turkish, dark, and the optional prayer lock.</sub>

## Features

- **Menu bar icon with urgency colour.** Green when there is plenty of time, red when the next prayer is close.
- **Blink reminder.** Under 45 minutes the icon blinks, faster as time runs out (from a 4 s cycle down to 1 s). "I've prayed" silences it until the next prayer. There is no reminder between sunrise and noon, since no prayer is due.
- **Prayer notifications** per prayer, each switchable, with optional sound and an adjustable "coming up" reminder.
- **Prayer lock (optional).** Locks the screen for a set time at, before or after a prayer, with a one-minute warning, a countdown and the rak'at counts for your madhhab (Hanafi, Shafi'i, Maliki, Hanbali). Off by default.
- **Offline first.** About a month of times is fetched at once and stored with SwiftData. When fewer than three days remain the cache refills itself and past days are pruned.
- **Location picker** for country, city and district, asked once and changeable in Settings.
- **Main window** with today's times, Hijri and Gregorian dates and the countdown.
- **Multilingual:** Turkish (Türkçe), English and German (Deutsch). Follows your system language.
- **Privacy friendly.** Only the chosen district ID is sent to the times API. No analytics, no accounts, no location access.

## Languages

| Language | Status |
| --- | --- |
| Türkçe | source language |
| English | complete |
| Deutsch | complete |

Strings live in `NamazVakti/Localizable.xcstrings`. To add a language, add it to the project in Xcode and translate the catalog.

## Architecture

MVVM on `@Observable`, with `async/await` throughout and no Combine. `NamazVaktiApp` is the composition root: it builds every service once and injects the same objects into both the window and the menu bar scene, so both share one source of truth.

```
NamazVaktiApp (composition root)
├── URLSessionEzanVaktiService   HTTP client for ezanvakti.emushaf.net
├── PrayerTimesRepository        SwiftData cache with automatic refill
├── LocationStore                selected location (UserDefaults)
├── SettingsStore                user preferences (UserDefaults)
├── NotificationScheduler        local notifications (UserNotifications)
└── PrayerTimesViewModel         next prayer, progress, countdown, menu bar icon state
```

- Time-dependent values are computed from an injected `now`, which keeps them testable.
- Notifications are rescheduled on every cache refresh and settings change, capped at the nearest 60 to stay under the system limit of 64.

### Two hard-won menu bar rules

`MenuBarExtra` labels are sensitive on macOS (details at the top of `MenuBarLabelView.swift`):

1. **No `TimelineView` in the label.** The status item runs the label without waiting for `requestUpdate(after:)`, and the app falls into an endless update loop at launch.
2. **Cache `NSImage`s per colour step** (`MenuBarIconCache`), so SwiftUI sees "nothing changed" between evaluations. A background ticker writes only when the icon actually changes.

## API

| Endpoint | Returns |
| --- | --- |
| `GET /ulkeler` | countries |
| `GET /sehirler/{countryID}` | cities |
| `GET /ilceler/{cityID}` | districts |
| `GET /vakitler/{districtID}` | about a month of daily times |

## Build and run

Requires macOS 26.5 or later and Xcode 26. Open `NamazVakti.xcodeproj`, choose the **NamazVakti** scheme and press ⌘R. The first launch asks for notification permission and a location (country, city, district).

---

<sub>Made by **Emrah Atalay** at <a href="https://eatalay.dev/en">eatalay.dev</a>: web and mobile apps, games and automation, built with AI and finished by a human. Need a native app? <a href="mailto:info@eatalay.dev">info@eatalay.dev</a></sub>
