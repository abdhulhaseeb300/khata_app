# khata_app

An offline-first, multi-tenant shop ledger application built with Flutter and Dart for managing customer accounts, transactions, permanent archive records, and shop branding locally on a device.

## Features
- Track customer balances, credits, and debits completely offline
- Isolate data by username for multiple shop accounts on one device
- Sign in with password, fingerprint, or face authentication and remember the last user
- View and maintain permanent customer records
- Set up and lock shop profile branding with multi-language support

## Technologies Used
- Flutter
- Dart
- Drift (SQLite)
- Provider
- `local_auth` and `shared_preferences`

## Prerequisites
Ensure the following are installed on your system:
- Flutter SDK
- Android Studio or Visual Studio Code
- A connected device or emulator (with `FlutterFragmentActivity` configured for Android biometrics)

## Getting Started
If you are new to Flutter or working with local databases, here are helpful resources:
- [Flutter Codelab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Drift Documentation](https://drift.simonbinder.eu/)
- [Flutter Official Documentation](https://docs.flutter.dev/)

## How to Run
```bash
# Clone this repository
git clone [https://github.com/abdhulhaseeb300/khata_app.git](https://github.com/abdhulhaseeb300/khata_app.git)

# Navigate into project folder
cd khata_app

# Get dependencies
flutter pub get

# Regenerate Drift files if schema changes
dart run build_runner build --delete-conflicting-outputs

# Run the app
flutter run
