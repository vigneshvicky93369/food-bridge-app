# 🍱 Food Bridge v3.0

**Connecting Hearts, Ending Hunger**

A Flutter mobile app for food donation and redistribution.

---

## 🚀 Setup & Run

### Prerequisites
- Flutter SDK 3.x installed → https://flutter.dev/docs/get-started/install
- Android Studio or VS Code with Flutter extension
- Android device or emulator

### Steps

```bash
# 1. Extract the zip, navigate to project folder
cd food_bridge_v3

# 2. Install dependencies
flutter pub get

# 3. Run on connected device/emulator
flutter run

# 4. Build APK (for sharing/installing)
flutter build apk --release
# APK will be at: build/app/outputs/flutter-apk/app-release.apk
```

---

## ✨ Features in v3.0

| Feature | Description |
|---|---|
| 🎬 Splash Screen | Animated launch screen |
| 🔐 Login / Register | Full auth UI with role selection |
| 🏠 Home Dashboard | Live food listings, stats, category filter |
| 🍽️ Donate Food | Full form: photo, category, quantity, urgency |
| 🔍 Find Food | Search + filter + category chips |
| 📊 Impact Screen | Stats, bar chart, leaderboard |
| 👤 Profile | User info, history, settings, logout |
| 🔔 Notifications | Real-time alerts with unread badges |
| 🔖 Bookmarks | Save food listings |
| ⚡ Urgent Filter | Filter expiring-soon donations |

---

## 📁 Project Structure

```
lib/
├── main.dart                  # App entry point
├── theme/
│   └── app_theme.dart         # Colors, fonts, styles
├── models/
│   └── food_donation.dart     # Data models
├── data/
│   └── mock_data.dart         # Sample data
└── screens/
    ├── splash_screen.dart
    ├── login_screen.dart
    ├── register_screen.dart
    ├── home_screen.dart
    ├── donate_food_screen.dart
    ├── receive_food_screen.dart
    ├── impact_screen.dart
    ├── profile_screen.dart
    └── notifications_screen.dart
```

---

## 🎨 Design

- **Primary Color**: Green `#4CAF50`
- **Accent Color**: Orange `#FF7043`
- **Font**: System default (clean, readable)
- **Style**: Material 3, card-based UI

---

## 🔮 Future Enhancements

- Firebase backend (auth + real-time database)
- Google Maps integration for pickup location
- Push notifications
- Chat between donor & receiver
- Tamil/Hindi language support
- Dark mode

---

Made with ❤️ for Food Bridge
