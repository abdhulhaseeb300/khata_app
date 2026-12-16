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
