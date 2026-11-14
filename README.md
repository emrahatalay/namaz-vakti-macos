<img src=".github/readme/banner.svg" width="100%" alt="NamazVakti — macOS menu bar app for daily prayer times. The next prayer, always one glance away.">

**A prayer-times app that lives in the macOS menu bar.** The icon's colour moves from green to red as the next prayer approaches, and it starts to blink when less than 45 minutes are left. One click shows the day's six times and a countdown. Times come from Diyanet data via the [ezanvakti.emushaf.net](https://ezanvakti.emushaf.net) API, are cached locally and keep working offline.

> Native macOS, SwiftUI and SwiftData, no third-party dependencies. The interface is in Turkish.

## Features

- **Menu bar icon with urgency colour.** Green when there is plenty of time, red when the next prayer is close.
- **Blink reminder.** Under 45 minutes the icon blinks, faster as time runs out (from a 4 s cycle down to 1 s). "Namazı kıldım" (I've prayed) silences it until the next prayer. There is no reminder between sunrise and noon, since no prayer is due.
- **Notifications** per prayer, each switchable, with optional sound and an adjustable "coming up" reminder.
- **Offline first.** About a month of times is fetched at once and stored with SwiftData. When fewer than three days remain the cache refills itself and past days are pruned.
- **Location picker** for country, city and district, asked once and changeable in Settings.
- **Main window** with today's times, Hijri and Gregorian dates and the countdown.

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

## Run it

macOS 26.5 or later and Xcode 26. Open `NamazVakti.xcodeproj`, choose the **NamazVakti** scheme and press ⌘R. The first launch asks for notification permission and a location.

## How it was built

Built with an AI agent team and reviewed line by line by me, including the menu bar performance fixes above.

---

<sub>Made by **Emrah Atalay** at <a href="https://eatalay.dev/en">eatalay.dev</a>: mobile apps, games and automation, built with AI and finished by a human. Need a native app? <a href="mailto:info@eatalay.dev">info@eatalay.dev</a></sub>
