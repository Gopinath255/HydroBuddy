# 💧 AquaVibe - Customizable Water Reminder App

AquaVibe is a cross-platform **Flutter** water intake & reminder application designed to keep you hydrated throughout your daily routine.

---

## 🌟 Key Features

- **Hourly Vibration Alerts:** Automatically reminds you to drink water every 1 hour via mobile vibration.
- **30-Second Vibration Duration:** The vibrator pulses for **30 seconds** (20 rhythmic cycles of 1,000ms buzz + 500ms pause) ensuring you never miss a reminder, with an instant "Stop Vibration & Drank Water" button to acknowledge and stop early.
- **Active Hours Protection (8:00 AM – 10:00 PM):** Alerts only trigger during daytime and evening, ensuring undisturbed sleep at night.
- **Fully Customizable:**
  - **Custom Reminder Intervals:** Choose between 30m, 45m, 1 hour (default), 1.5 hours, or 2 hours.
  - **Adjustable Active Hours:** Easily customize start and end times using the built-in time picker.
  - **Vibration Patterns:**
    - *30-Second Alarm* (Rhythmic pulse for 30s) [Default]
    - *Gentle Tap* (`200ms`)
    - *Double Pulse* (`250ms - 200ms - 250ms`)
    - *Hydration Wave* (`150ms - 250ms - 400ms`)
    - *Strong Alert* (`700ms - 300ms - 700ms`)
  - **Live "Test 30s Buzz" Preview:** Test the 30-second vibration pattern with a live countdown bar directly on your physical device.
- **Daily Water Intake Tracker:**
  - Interactive circular progress indicator.
  - Quick-log buttons for **+250 ml (1 glass)** and **+500 ml (1 bottle)**.
  - Configurable daily goal (1,000 ml to 4,000 ml).
  - Auto-resets daily or manual reset option.

---

## 📁 Project Architecture

```
water_reminder_app/
├── android/
│   └── app/src/main/
│       └── AndroidManifest.xml       # Vibration, exact alarm, & boot permissions
├── ios/
│   └── Runner/
│       └── Info.plist                # iOS notification configuration
├── lib/
│   ├── main.dart                     # App entry point & theme
│   ├── models/
│   │   └── reminder_settings.dart    # Settings model & vibration profiles
│   ├── services/
│   │   ├── notification_service.dart # Local notifications, exact alarms & vibration
│   │   └── storage_service.dart      # SharedPreferences persistence
│   ├── screens/
│   │   ├── home_screen.dart          # Main dashboard & water tracker
│   │   └── settings_screen.dart      # Schedule, interval, & vibration customizer
│   └── widgets/
│       └── water_progress_indicator.dart # Circular water progress gauge
└── pubspec.yaml                      # Dependencies & package config
```

---

## 🚀 How to Run the App

### 1. Prerequisites
- [Flutter SDK](https://flutter.dev/docs/get-started/install) installed (version `>= 3.0.0`).
- Android Studio / VS Code configured with Flutter & Dart extensions.
- An Android device or iOS device / simulator connected.

### 2. Install Dependencies
Open a terminal inside the project directory:
```bash
cd water_reminder_app
flutter pub get
```

### 3. Run on Device
Connect your smartphone via USB (with USB Debugging enabled on Android) or launch an emulator:
```bash
flutter run
```

### 4. Build an APK for your Android Phone
To install directly on your phone:
```bash
flutter build apk --release
```
The APK will be generated at:
`build/app/outputs/flutter-apk/app-release.apk`.

---

## ⚙️ Android Battery Optimization Tip
Modern Android phones (MIUI, OneUI, ColorOS, OxygenOS) have strict aggressive battery killers. To guarantee vibration alarms buzz on the exact minute even when the screen is locked:
1. Go to your phone's **Settings > Apps > AquaVibe**.
2. Tap **Battery > Unrestricted** (or turn off *Battery Optimization*).
3. Allow **Auto-start / Background Activity**.
