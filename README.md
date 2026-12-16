# Khata App (`khata_app`)

An **offline-first, multi-tenant shop ledger application** built with Flutter and Dart for managing customer accounts, transactions, permanent archive records, and shop branding locally on a device.

## Key Features
- **100% Offline-First Storage:** Powered by **Drift (SQLite)** so shop owners can record credits, debits, and customer balances without an internet connection.
- **Multi-Tenant Isolation:** Scopes users, customers, transactions, permanent customer records, and shop profiles by `username` so multiple shop accounts can share a device safely.
- **Biometric & Session Login:** Uses `local_auth` for fingerprint/face authentication and `shared_preferences` to remember the last logged-in user for fast sign-in.
- **Locked Shop Profile & Localization:** Supports one-time shop branding setup and multi-language switching via `Provider`.

## Tech Stack
- **Framework:** Flutter (Dart)
- **Local Database:** Drift (`sqlite3`)
- **State Management:** Provider
- **Authentication & Storage:** `local_auth`, `shared_preferences`

## Project Structure
```text
lib/
├── Database/        # Drift schema (v7) and generated code (model.dart, model.g.dart)
├── Provider/        # Ledger and language state providers
├── localization/    # App localization helpers
├── views/           # Login, home, customer details, add customer, permanent records
├── widgets/         # Drawer, settings, and transaction tiles
└── main.dart        # App entry point and provider setup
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
