<div align="center">
  <img src="docs/assets/app_logo.jpg" alt="DestAlert Logo" width="110" />
  <h1>DestAlert</h1>
  <p><strong>Never Miss Your Destination.</strong></p>
  <p>
    A GPS-driven destination wake-up alarm Android application built with Flutter, OpenStreetMap, multi-provider road routing, and reliable background tracking.
  </p>

  <p>
    <img src="https://img.shields.io/badge/Version-2.2.7%20(Build%2045)-005EB2?style=flat-square" alt="Version 2.2.7 Build 45" />
    <img src="https://img.shields.io/badge/Platform-Android%207.0%2B-006E2F?style=flat-square" alt="Android 7.0+" />
    <img src="https://img.shields.io/badge/Flutter-3.x%20%7C%20Dart-2589F5?style=flat-square" alt="Flutter & Dart" />
    <img src="https://img.shields.io/badge/Maps-OpenStreetMap%20%2B%20OSRM-005EB2?style=flat-square" alt="OpenStreetMap & OSRM" />
  </p>

  <p>
    <a href="https://udhaya987.github.io/travel-alarm-app/"><strong>Download Page</strong></a> •
    <a href="https://udhaya987.github.io/travel-alarm-app/releases/travel-alarm.apk"><strong>Direct Release APK (57.0 MB)</strong></a> •
    <a href="https://travel-alarm-app.vercel.app/"><strong>Web App (Vercel)</strong></a>
  </p>
</div>

---

## About DestAlert

**DestAlert** helps commuters, bus passengers, train travellers, and daily riders rest peacefully during transit without missing their stop. Instead of relying on fixed countdown timers that fail when traffic slows down or routes change, DestAlert monitors your live GPS position in the background, calculates road-network distance and ETA, and triggers a full wake-up alarm (audio, vibration, and voice announcement) as soon as you enter your chosen wake-up radius.

---

## Screenshots

| Home Dashboard | Active Live Navigation | Navigation Notification | Settings & Customization |
| :---: | :---: | :---: | :---: |
| <img src="docs/assets/screenshots/home.jpg" alt="DestAlert Home Screen" width="210" /> | <img src="docs/assets/screenshots/navigation.jpg" alt="DestAlert Active Journey" width="210" /> | <img src="docs/assets/screenshots/notification.jpg" alt="DestAlert Navigation Notification" width="210" /> | <img src="docs/assets/screenshots/settings.jpg" alt="DestAlert Settings" width="210" /> |

---

## Implemented Features

### Navigation, Maps & GPS Engine
- **Destination Search (`lib/screens/destination/destination_search_screen.dart`):** Place search powered by Mappls (optional API key) and Nominatim / Photon OpenStreetMap geocoding, plus quick access to saved places.
- **Interactive OpenStreetMap Picker (`lib/screens/destination/map_selection_screen.dart`):** Tap anywhere on the map to pin a stop, view coordinates, and confirm destination.
- **Road Routing & ETA (`lib/services/route_service.dart`):** Supports Mappls Routing, HERE Routing v8, Google Routes API (`TRAFFIC_AWARE`), and OSRM (default zero-key fallback), plus an **Open in Waze** deep-link action (`com.travelalarm.travel_alarm_app/navigation_actions`).
- **Live Compass & Bearing Rotation (`lib/screens/tracking/live_tracking_screen.dart`, `MainActivity.kt`):** Uses Android `TYPE_ROTATION_VECTOR` (with accelerometer + magnetometer fallback and `Surface.ROTATION_*` display remapping) when stationary and GPS bearing when moving (`>= 2.0 m/s`), rotating the map and direction arrow smoothly with a stationary noise deadband.
- **Accuracy-Checked Geofencing & Background Road Tracking (`lib/services/distance_service.dart`, `lib/services/background_tracking_service.dart`):** Rejects low-accuracy GPS fixes (`> 100 m`) and implausible GPS jumps, matches live GPS coordinates against the active OSRM road-route geometry in both foreground and background isolates, applies 2-fix hysteresis near the wake-up boundary, triggers immediately at `<= 50%` of the selected radius, recalculates routes when off-route, and recovers persisted active journeys if Android restarts the foreground service.
- **Adjustable Wake-Up Radius (`lib/screens/destination/alarm_distance_screen.dart`):** Quick presets (`100 m`, `250 m`, `500 m`, `750 m`, `1.0 km`, `2.0 km`) and custom radius support (`50 m` – `5000 m`).

### Alarm Audio, Haptics & Voice
- **10 Built-in Original Alarm Tones (`assets/sounds/`):** `Classic Mechanical Bell`, `Digital Watch Beep`, `Twin Bell Ring`, `Retro Electronic`, `Gentle Melody Chime`, `Synth Bell Chime`, `Marimba Alert`, `Metallic Chime`, `Birdsong Wake`, and `Industrial Siren`.
- **Custom Ringtone from Phone (`lib/screens/settings/sound_selection_screen.dart`):** Browse internal storage via `file_picker` (`MP3`, `WAV`, `OGG`, `M4A`), copy into app documents storage for persistent access across restarts, preview, and play automatically during alarm triggers with graceful fallback if a file becomes unavailable.
- **Exclusive Bluetooth Audio Routing (`lib/services/alarm_service.dart`, `MainActivity.kt`):** Detects connected classic Bluetooth A2DP/SCO and BLE audio output devices via `AudioManager` / `AudioDeviceCallback` and routes alarm audio exclusively to Bluetooth when connected, automatically falling back to the phone speaker if disconnected.
- **Vibration & Voice Announcements:** Simultaneous repeating vibration loop (`vibration`) and Android `TextToSpeech` voice wake-up announcements (`"Wake up! Your destination is approaching!"`).
- **Alarm Alert Screen (`lib/screens/alarm/alarm_trigger_screen.dart`):** Displays remaining distance, alarm trigger radius, **Snooze** (`1`–`10` min), and **Stop Alarm • I'm Awake**.

### Personalization, History & Updates
- **Onboarding & User Profile (`lib/screens/onboarding/`, `lib/screens/profile/`):** Optional name setup, Home and College/Work saved places (searchable or pinned on map), and completed journey counter.
- **Saved Destinations & Journey History (`lib/screens/destination/saved_destinations_screen.dart`, `lib/screens/history/journey_history_screen.dart`):** One-tap destination reuse and persisted trip history (`SharedPreferences`).
- **Responsive Navigation (`lib/screens/home/home_screen.dart`):** 4-tab bottom `NavigationBar` (`Saved Places`, `Home`, `History`, `Profile`) in portrait mode, switching automatically to a left `NavigationRail` in landscape mode, with back-to-Home and double-back-to-exit (`PopScope`).
- **Appearance Customization (`lib/core/theme/app_colors.dart`, `lib/screens/settings/accent_theme_screen.dart`, `lib/screens/settings/settings_screen.dart`):** 8 3-colour theme presets (`Ocean`, `Crimson`, `Violet`, `Sage`, `Amber`, `Rose`, `Vanilla Gold`, `Mono`) plus an interactive **Color Studio** (Hue/Saturation color wheel, Saturation & Lightness sliders, and `Roll color`) and 4 font-scale presets (`Small`, `Normal`, `Large`, `Extra Large`) that compose cleanly with system font scaling (80%–200%).
- **Update Checker (`lib/services/update_service.dart`, `lib/screens/updates/app_update_screen.dart`):** Checks `releases/manifest.json` over HTTPS with SHA-256 verification and links directly to the release download page.

---

## Android Navigation Notification

DestAlert uses a single consolidated native Android notification implementation via [DestalertNavNotifPlugin.kt](packages/destalert_nav_notif/android/src/main/kotlin/com/travelalarm/destalert_nav_notif/DestalertNavNotifPlugin.kt) across **both** the foreground UI isolate and the `flutter_background_service` background isolate on notification ID `888` (`travel_alarm_tracking` channel):

- **Header:** Monochrome white-on-transparent small icon (`ic_stat_arrivio`), full-colour DestAlert large icon (`ic_launcher`), **DestAlert** app title, and notification timestamp (`DecoratedCustomViewStyle`).
- **Navigation Content:** Blue navigation arrow (`ic_nav_arrow`), bold current instruction (`Head along route` / turn instruction), and live remaining road distance + destination (`e.g. 21.7 km • Chennai Institute Of Technology`).
- **Progress Bar:** Rounded horizontal blue progress bar (`progress_navigation_blue.xml`) updated dynamically from remaining road-route progress.
- **Exit Action:** Full-width rounded **Exit navigation** button (`bg_exit_nav_button.xml`) wired via `PendingIntent` (`ACTION_REQUEST_EXIT_NAVIGATION`) to confirm on either `LiveTrackingScreen` or `HomeScreen` before stopping navigation, alarm audio, and the background foreground service.

---

## Technology Stack

| Layer | Technologies Verified in `pubspec.yaml` & `android/` |
| :--- | :--- |
| **Framework & Language** | Flutter (Dart SDK `>=3.4.0 <4.0.0`), Kotlin (Android) |
| **State Management** | `provider` (`AppState` `ChangeNotifier`) |
| **Maps & Geocoding** | `flutter_map`, `latlong2`, OpenStreetMap tiles, Nominatim / Photon |
| **Road Routing** | OSRM (`router.project-osrm.org`), optional Mappls / HERE v8 / Google Routes |
| **GPS & Background** | `geolocator`, `flutter_background_service`, `permission_handler`, `connectivity_plus` |
| **Notifications** | `destalert_nav_notif` (native `RemoteViews` + `DecoratedCustomViewStyle`), `flutter_local_notifications` |
| **Audio & Haptics** | `audioplayers`, `vibration`, `file_picker`, Android `AudioManager` & `TextToSpeech` |
| **Storage & Updates** | `shared_preferences`, `path_provider`, `http`, `crypto`, `package_info_plus`, `open_filex`, `share_plus` |

---

## Project Structure

```text
alarm app/
├── android/
│   └── app/
│       ├── build.gradle.kts                       # Android SDK 36, minSdk 24, release signing config
│       └── src/main/
│           ├── AndroidManifest.xml                # Permissions & background service declarations
│           ├── kotlin/com/travelalarm/travel_alarm_app/
│           │   └── MainActivity.kt                # TTS, Bluetooth AudioDeviceCallback, Compass EventChannel, Waze/exit actions
│           └── res/
│               ├── drawable-*/ic_stat_arrivio.png # Monochrome DestAlert notification small icon
│               ├── layout/                        # Collapsed & expanded RemoteViews notification XML
│               └── mipmap-*/                      # Adaptive & legacy DestAlert launcher icons
├── assets/
│   ├── images/app_logo.jpg                        # Official DestAlert logo
│   └── sounds/                                    # 10 original .wav alarm tones
├── docs/
│   ├── index.html                                 # GitHub Pages download website
│   ├── assets/                                    # Web logo & real device screenshots
│   └── releases/
│       ├── manifest.json                          # Release metadata & SHA-256
│       └── travel-alarm.apk                       # Release-signed Android APK
├── lib/
│   ├── main.dart                                  # App entry point & global theme/text-scaler wrapper
│   ├── core/                                      # Constants, theme presets, distance/ETA formatters
│   ├── models/                                    # AlarmSettings, Destination, JourneyRecord, UserProfile, UpdateManifest
│   ├── screens/                                   # Splash, Onboarding, Home, Search, Map, Tracking, Alarm, History, Profile, Settings, Updates
│   ├── services/                                  # Alarm, BackgroundTracking, Distance, Location, Notification, Route, Storage, Update
│   ├── state/app_state.dart                       # Central application state, 8-state NavigationTrackingState & geofence/alarm orchestration
│   └── widgets/                                   # Reusable cards, buttons, distance selector, progress gauge, logo
├── packages/destalert_nav_notif/                  # Local Android plugin for unified foreground/background navigation notifications
├── releases/                                      # Mirror of latest manifest.json & travel-alarm.apk
├── test/travel_alarm_test.dart                    # Unit & widget test suite
└── pubspec.yaml
```

---

## Android Permissions (`AndroidManifest.xml`)

| Permission | Purpose |
| :--- | :--- |
| `INTERNET`, `ACCESS_NETWORK_STATE` | Map tiles, destination search, road routing, and update checks. |
| `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION` | Live GPS coordinates, distance calculation, and map centering. |
| `ACCESS_BACKGROUND_LOCATION` | Continuous destination geofence monitoring when minimized or screen-locked. |
| `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION` | Runs Android's required foreground location service with persistent notification. |
| `POST_NOTIFICATIONS` | Displays live navigation tracking, wake-up alarm, and update notifications (Android 13+). |
| `WAKE_LOCK`, `VIBRATE`, `USE_FULL_SCREEN_INTENT` | Wakes screen and vibrates reliably when an arrival alarm triggers. |
| `BLUETOOTH`, `BLUETOOTH_CONNECT` | Detects connected Bluetooth audio output devices for exclusive Bluetooth alarm routing. |

---

## Download & Installation

- **GitHub Pages Download Page:** https://udhaya987.github.io/travel-alarm-app/
- **Direct Release APK (`v2.2.7`, Build `45`, `57.0 MB`):** https://udhaya987.github.io/travel-alarm-app/releases/travel-alarm.apk
- **Release Metadata:** [`docs/releases/manifest.json`](docs/releases/manifest.json)
- **APK SHA-256:** `44e36fabba2d17c82f20a7340dd8627d9b33d9928a21a41a5a79da2e75f84257`

> **Note:** If you previously installed an older debug-signed build (`v2.1.x` or earlier), uninstall it once before installing `v2.2.7+45` so Android accepts the dedicated release signing certificate.

### Build from Source

1. Clone the repository:
   ```bash
   git clone https://github.com/udhaya987/travel-alarm-app.git
   cd travel-alarm-app
   ```
2. Install Flutter packages:
   ```bash
   flutter pub get
   ```
3. Run on a connected Android device:
   ```bash
   flutter run
   ```
4. Build a release APK:
   ```bash
   flutter build apk --release
   ```

---

## Testing

Automated tests are located in [`test/travel_alarm_test.dart`](test/travel_alarm_test.dart) and executed with:

```bash
flutter test --no-pub
```

Verified automated coverage (**19 / 19 tests passing** on `v2.2.7+45`):
- Haversine distance calculations, coordinate validation, accuracy rejection (`> 100 m`), 2-fix hysteresis, smart distance suggestions, and route polyline off-route detection (`DistanceService`).
- Distance/duration formatting, `RouteEstimate` arrival timestamps, `JourneyRecord` & `AlarmSettings` JSON round-trips, and semantic version comparisons.
- Widget rendering and navigation for `TravelAlarmLogo`, `DistanceSelector`, `JourneyProgressGauge`, `AlarmTriggerScreen` (`Stop` / `Snooze`), `HomeScreen`, `LiveTrackingScreen` (`Stop` confirmation), and `SoundSelectionScreen` (all 10 built-in tones).

Physical Android device verification (live GPS movement, compass/bearing rotation, background service persistence when minimized, Bluetooth-only audio routing, and Android notification shade appearance) requires testing on a physical device.

---

## Developer & Contributions

- **Repository:** https://github.com/udhaya987/travel-alarm-app
- **Issues & Bug Reports:** Open an issue in the GitHub repository with your Android version, device model, and reproduction steps.
- **Contributions:** Fork the repository, create a feature branch, run `flutter test`, and open a pull request.
