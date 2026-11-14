# Travel Alarm Mobile App (Flutter)

A high-fidelity Flutter implementation of the **Travel Alarm Mobile App** designed in Stitch (Project ID: `10910446392918467004`).

---

## 📱 Stitch Project Overview

- **Project ID**: `10910446392918467004`
- **Project Title**: *Travel Alarm Mobile App*
- **Theme Movement**: *Refined Dark Minimalism with Tactile Precision*
- **Core Palette**:
  - `Surface`: Deep Midnight `#0B132B`
  - `Primary`: Cosmic Cyan `#00F5D4`
  - `Secondary`: GPS Emerald `#10B981`
  - `Container`: Tactical Slate `#16223F` & `#1E2D52`
  - `Text/Glyph`: High-contrast Ice Silver `#F1F5F9`

---

## 🚀 Screens Implemented

1. **Home Screen (`lib/screens/home_screen.dart`)**
   - Brand logo with live pulsing status indicator.
   - Honest GPS Telemetry chip (`GPS: Ready • High Accuracy ±8m`).
   - Tap-to-search destination input.
   - Expandable map preview drawer with transit pin.
   - Pre-arrival alarm distance selector (250m, 500m Default, 1.0km) and granular slider drawer (100m - 3000m).
   - "START ALARM" CTA and active guard toast overlay.

2. **Destination Selection Screen (`lib/screens/destination_selection_screen.dart`)**
   - Header with back navigation, logo, and user status.
   - Search input and auto-snapped station badge (Platform 4 & Main Concourse).
   - Interactive Tactical Map Canvas (`TacticalMapView`) with route gradient polyline, commuter origin node, destination pin, and 500m wake zone ring.
   - Live journey telemetry (Distance 14.2 km, Est. Travel 38 min, Radius 500 m).
   - "CONFIRM DESTINATION" primary action.

3. **Alarm Distance Selection Screen (`lib/screens/alarm_distance_screen.dart`)**
   - Proximity buffer simulation schematic (Commuter -> Wake Up threshold -> Station target).
   - 6 Presets: 100m (Light sleeper), 250m (Walking), 500m (Recommended Default), 750m (Bus/Metro), 1.0km (Suburban rail), 2.0km (Deep sleeper).
   - Custom distance stepper with +/- buttons and unit toggle (`m` / `km`).
   - Reassurance micro-banner for Do Not Disturb bypass.
   - "Save Distance" CTA with feedback.

4. **Active Alarm Screen (`lib/screens/active_alarm_screen.dart`)**
   - Live Tracking active beacon and volume/vibration status.
   - Destination Station Badge (`Chennai Central Zone 1`).
   - Circular Proximity Gauge with animated glowing arc and center distance countdown (`2.4 Kilometres`).
   - Telemetry 2x2 grid: GPS Status, GPS Precision (±8m to ±12m), Geofence Radius (500m), ETA (~6 min).
   - Live mini route tracking banner (`Approaching Basin Bridge Jn • 38 km/h`).
   - "Cancel Alarm" confirmation modal & threshold trigger test action.

5. **Wake-Up Alarm Screen (`lib/screens/wake_up_screen.dart`)**
   - Audio & Haptic Status Pill with animated equalizer soundwave bars.
   - Concentric expanding soundwave rings with pulsing beacon.
   - Approaching stop progress bar (88% covered, 480m remaining).
   - Primary 64px "I'M AWAKE" button (transitions to green "ALARM STOPPED" and completes trip).
   - Secondary "Snooze (2 Min)" button.

---

## 🛠️ Project Structure

```
alarm app/
├── lib/
│   ├── main.dart
│   ├── models/
│   │   ├── alarm_model.dart
│   │   └── destination.dart
│   ├── screens/
│   │   ├── active_alarm_screen.dart
│   │   ├── alarm_distance_screen.dart
│   │   ├── destination_selection_screen.dart
│   │   ├── home_screen.dart
│   │   └── wake_up_screen.dart
│   ├── services/
│   │   └── alarm_service.dart
│   ├── theme/
│   │   ├── app_colors.dart
│   │   └── app_typography.dart
│   └── widgets/
│       ├── audio_haptic_pill.dart
│       ├── circular_proximity_gauge.dart
│       ├── tactical_map_view.dart
│       └── telemetry_card.dart
├── web/
│   ├── index.html
│   └── manifest.json
├── pubspec.yaml
└── README.md
```

---

## 🏃 Running the App

Once Flutter is installed and added to PATH:

```bash
# 1. Fetch dependencies
flutter pub get

# 2. Run on Chrome (Web)
flutter run -d chrome

# 3. Or run on an Android Device / Emulator
flutter run -d android

# 4. Or run on Windows Desktop
flutter run -d windows
```
