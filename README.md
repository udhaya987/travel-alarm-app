# Travel Alarm — IN TIME (Flutter)

**Never Miss Your Destination.**  
A GPS-driven destination wake-up alarm Android application built with Flutter, OpenStreetMap, OSRM road routing, and customizable audio/vibration/voice alerts.

- **Latest Release:** `v1.3.4` (Build `12`)
- **Download Page:** https://udhaya987.github.io/travel-alarm-app/
- **Direct APK Download:** https://udhaya987.github.io/travel-alarm-app/releases/travel-alarm.apk

---

## 🎨 Visual Identity & Theme

- **Logo:** Official **IN TIME** logo (`assets/images/app_logo.jpg`) integrated into the splash screen, home header, about screen, and Android adaptive launcher icon.
- **Theme:** Light & Minimal Cyan-Blue Palette (`lib/core/theme/app_colors.dart`, `lib/core/theme/app_theme.dart`):
  - Primary: `#29B6D8`
  - Secondary: `#55C5E3`
  - Light Blue: `#EAF8FC`
  - Pale Blue: `#F3FAFC`
  - Main Background: `#FAFCFD`
  - Card Background: `#FFFFFF`
  - Primary Text: `#20232B`
  - Secondary Text: `#858B96`
  - Border: `#E6EEF2`

---

## 🚀 Key Features

- **Personalized Onboarding & Profile** (`lib/screens/onboarding/`, `lib/screens/profile/`): Save your name, Home, College/Work, and favourite stops using search or an interactive map picker.
- **OpenStreetMap & Destination Search** (`lib/screens/destination/`): Search bus stops, railway stations, landmarks, or addresses via Nominatim, or tap directly on the interactive OpenStreetMap canvas.
- **Adjustable Wake-Up Distance**: Choose `100 m`, `250 m`, `500 m` (default), `750 m`, `1.0 km`, `2.0 km`, or a custom radius from `50 m` to `5000 m`.
- **Live Road Distance & ETA** (`lib/services/route_service.dart`, `lib/screens/tracking/`): Real-time OSRM road route distance, ETA, arrival clock time, GPS accuracy filtering (`> 100 m` rejected, 2-fix hysteresis near threshold), and live map tracking.
- **Intelligent Wake-Up Alarm** (`lib/services/alarm_service.dart`, `lib/screens/alarm/`): Distinctive repeating alert tones, vibration, optional voice announcement, and Stop / Snooze controls.
- **Journey History & Quick Reuse** (`lib/screens/history/`): Saves completed journeys with road route distance and duration for one-tap reuse.
- **In-App Update Checker** (`lib/services/update_service.dart`, `lib/screens/updates/`): Checks `docs/releases/manifest.json` with SHA-256 verification and Android APK install support.

---

## 🛠️ Project Structure

```text
alarm app/
├── lib/
│   ├── main.dart
│   ├── core/
│   │   ├── constants/app_constants.dart
│   │   ├── theme/app_colors.dart
│   │   ├── theme/app_theme.dart
│   │   └── utils/distance_formatter.dart
│   ├── models/
│   │   ├── alarm_settings.dart
│   │   ├── destination.dart
│   │   ├── journey.dart
│   │   ├── update_manifest.dart
│   │   └── user_profile.dart
│   ├── screens/
│   │   ├── alarm/alarm_trigger_screen.dart
│   │   ├── destination/
│   │   │   ├── alarm_distance_screen.dart
│   │   │   ├── destination_search_screen.dart
│   │   │   ├── map_selection_screen.dart
│   │   │   └── saved_destinations_screen.dart
│   │   ├── history/journey_history_screen.dart
│   │   ├── home/home_screen.dart
│   │   ├── onboarding/onboarding_screen.dart
│   │   ├── profile/
│   │   │   ├── personal_info_screen.dart
│   │   │   └── user_profile_screen.dart
│   │   ├── settings/
│   │   │   ├── about_screen.dart
│   │   │   └── settings_screen.dart
│   │   ├── splash/splash_screen.dart
│   │   ├── tracking/
│   │   │   ├── journey_confirmation_screen.dart
│   │   │   └── live_tracking_screen.dart
│   │   └── updates/app_update_screen.dart
│   ├── services/
│   │   ├── alarm_service.dart
│   │   ├── background_tracking_service.dart
│   │   ├── distance_service.dart
│   │   ├── location_service.dart
│   │   ├── notification_service.dart
│   │   ├── route_service.dart
│   │   ├── storage_service.dart
│   │   └── update_service.dart
│   ├── state/app_state.dart
│   └── widgets/
│       ├── custom_buttons.dart
│       ├── destination_cards.dart
│       ├── distance_selector.dart
│       ├── journey_progress.dart
│       └── travel_alarm_logo.dart
├── test/travel_alarm_test.dart
├── docs/
│   ├── index.html
│   └── releases/
│       ├── manifest.json
│       └── travel-alarm.apk
├── pubspec.yaml
└── README.md
```

---

## 🏃 Running & Building

```bash
# 1. Install dependencies
flutter pub get

# 2. Run unit & widget tests
flutter test

# 3. Run on a connected Android device
flutter run -d android

# 4. Build release APK
flutter build apk --release
```
