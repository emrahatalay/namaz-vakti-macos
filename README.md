<img src=".github/readme/banner.svg" width="100%" alt="Namaz Vakti: macOS menu bar app for daily prayer times (ezan vakti, salah times, Gebetszeiten). The next prayer, always one glance away.">

<h1 align="center">Namaz Vakti</h1>

<p align="center">
  <strong>Prayer times for the macOS menu bar.</strong><br>
  Free, native and offline first. No accounts, no tracking.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/macOS-26.5%2B-000000?logo=apple&logoColor=white" alt="Requires macOS 26.5 or later">
  <img src="https://img.shields.io/badge/SwiftUI-SwiftData-F05138?logo=swift&logoColor=white" alt="Built with SwiftUI and SwiftData">
  <img src="https://img.shields.io/badge/dependencies-none-2ea44f" alt="No third-party dependencies">
  <img src="https://img.shields.io/badge/languages-TR%20%7C%20EN%20%7C%20DE-0969da" alt="Available in Turkish, English and German">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue" alt="MIT License"></a>
</p>

<p align="center">
  <a href="#features">Features</a> ·
  <a href="#getting-started">Getting started</a> ·
  <a href="#privacy">Privacy</a> ·
  <a href="#architecture">Architecture</a> ·
  <a href="#contributing">Contributing</a> ·
  <a href="#license">License</a>
</p>

**Namaz Vakti** (Prayer Times / Gebetszeiten) shows the daily Islamic prayer times (*ezan vakti*, *salah times*) in your menu bar: Imsak/Fajr, Sunrise, Dhuhr, Asr, Maghrib and Isha. The icon shifts from green to red as the next prayer approaches, and one click opens the day's times and a countdown.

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

| | |
| --- | --- |
| **Urgency at a glance** | The menu bar icon moves from green to red as the next prayer approaches. |
| **Blink reminder** | Under 45 minutes the icon pulses, faster as time runs out. "I've prayed" silences it until the next prayer. It stays quiet between sunrise and noon, and can be turned off. |
| **Notifications** | Switchable per prayer, with optional sound and an early reminder 5 to 60 minutes ahead. |
| **Prayer lock** | Optional, off by default. Covers the screen before, at or after a prayer. [See below](#prayer-lock). |
| **Offline first** | About a month of times is stored on your Mac and refilled automatically. |
| **Main window** | Today's times, upcoming days, Hijri and Gregorian dates and the countdown. |
| **Launch at login** | One switch in Settings. |
| **Three languages** | Turkish, English and German, following your system language. |

### Prayer lock

The prayer lock helps you step away from the computer. After a one-minute warning it covers every display for 5 to 60 minutes, showing a countdown, a verse or hadith, and the rak'at counts for your madhhab (Hanafi, Shafi'i, Maliki or Hanbali).

> [!IMPORTANT]
> The lock has no early exit button, and relaunching the app resumes it. Save your work when the warning appears, and use the 10-second trial in Settings first. It is a focus aid, not a security feature: it does not replace the macOS login lock.

## Getting started

### Requirements

- macOS 26.5 or later
- Xcode with the macOS 26.5 SDK or later

### Build from source

There is no prebuilt download yet, so build the app in Xcode:

1. Clone the repository and open the project.

   ```bash
   git clone https://github.com/emrahatalay/namaz-vakti-macos.git
   cd namaz-vakti-macos
   open NamazVakti.xcodeproj
   ```

2. Under **Signing & Capabilities**, select your own development team.
3. Choose the **NamazVakti** scheme and press <kbd>⌘</kbd><kbd>R</kbd>.

To check that the project compiles without a developer account:

```bash
xcodebuild -project NamazVakti.xcodeproj -scheme NamazVakti \
  CODE_SIGN_STYLE=Manual CODE_SIGN_IDENTITY=- DEVELOPMENT_TEAM= build
```

### First launch

Allow notifications if you want them, then pick your country, city and district. You can change the location and everything else later in Settings (<kbd>⌘</kbd><kbd>,</kbd>).

## Privacy

- **No analytics, accounts or ads.** The app's [privacy manifest](NamazVakti/PrivacyInfo.xcprivacy) declares no tracking and no collected data.
- **No location access.** You choose your location from a list.
- **One network service.** The app contacts only `ezanvakti.emushaf.net`, sending the IDs of the places you select. As with any web request, that server can see your IP address.
- **Sandboxed.** The only [entitlement](NamazVakti/NamazVakti.entitlements) beyond the App Sandbox is outgoing network access.

## Data source

Times come from **Diyanet** (Turkish Presidency of Religious Affairs) data through the [ezanvakti.emushaf.net](https://ezanvakti.emushaf.net) API. Namaz Vakti does not calculate times itself; if one looks wrong, compare it with your local mosque or official timetable.

| Endpoint | Returns |
| --- | --- |
| `GET /ulkeler` | Countries |
| `GET /sehirler/{countryID}` | Cities |
| `GET /ilceler/{cityID}` | Districts |
| `GET /vakitler/{districtID}` | About a month of daily times |

## Architecture

MVVM on `@Observable`, with `async/await` and no Combine. [`NamazVaktiApp`](NamazVakti/NamazVaktiApp.swift) is the composition root: it builds each service once and shares it between the window, the menu bar and Settings.

```text
NamazVaktiApp
├── URLSessionEzanVaktiService   HTTP client for the times API
├── PrayerTimesRepository        SwiftData cache with automatic refill
├── LocationStore                Selected location (UserDefaults)
├── SettingsStore                User preferences (UserDefaults)
├── NotificationScheduler        Local notifications
├── PrayerTimesViewModel         Next prayer, countdown, menu bar icon state
└── PrayerLockController         Lock warning and full-screen overlay
```

```text
NamazVakti/
├── Models/       API and SwiftData models
├── Services/     Networking and cache
├── Store/        Persisted location and settings
├── Support/      Notifications, prayer lock, formatting, theme
├── ViewModels/   Presentation logic
└── Views/        SwiftUI screens and components
```

<details>
<summary><strong>Implementation notes</strong></summary>

- **Cache:** it refills when fewer than three days remain, and each refill prunes past days.
- **Notifications:** they are rescheduled after cache refreshes and settings changes, limited to the nearest 60 to stay under the system limit of 64.
- **No `TimelineView` in the `MenuBarExtra` label.** It sends the app into an endless update loop at launch.
- **Menu bar images are cached per colour step** (`MenuBarIconCache`), and the ticker writes only when the icon changes. Details are at the top of [`MenuBarLabelView.swift`](NamazVakti/Views/MenuBarLabelView.swift).

</details>

## Contributing

Bug reports, ideas, translations and pull requests are welcome.

- **Report a bug or suggest a feature:** [open an issue](https://github.com/emrahatalay/namaz-vakti-macos/issues). For bugs, include your macOS version, the selected district and the steps to reproduce.
- **Send a change:** fork the repository, create a branch and open a pull request with a short description, plus screenshots for interface changes. Please open an issue first for larger changes.
- **Add a language:** add it to the project in Xcode, then translate [`Localizable.xcstrings`](NamazVakti/Localizable.xcstrings) and [`NamazVakti-InfoPlist.xcstrings`](NamazVakti/NamazVakti-InfoPlist.xcstrings). Turkish is the source language.

Please keep the project free of third-party dependencies, and leave your own signing team out of commits. Contributions are released under the project's MIT License.

## License

Namaz Vakti is available under the [MIT License](LICENSE). The license covers the source code, not the prayer time data, which belongs to its provider.

---

<sub>Made by **Emrah Atalay** at <a href="https://eatalay.dev/en">eatalay.dev</a>: web and mobile apps, games and automation, built with AI and finished by a human. Need a native app? <a href="mailto:info@eatalay.dev">info@eatalay.dev</a></sub>
