# Kosh

Offline pocket ledger for Android, iOS, and web. Track income and spend, split it by category, and see the month at a glance. Data stays on the device.

## Features

- Running balance with income vs spend for the selected month
- Add, edit, and delete entries
- Categories for food, travel, bills, shopping, health, fun, salary, freelance
- Category breakdown drawn with a custom painter (no chart package)
- INR by default, with a currency symbol setting
- Light and dark Material 3 themes
- Local JSON persistence through `shared_preferences`

## Stack

- Flutter / Dart
- `ChangeNotifier` for app state
- `shared_preferences` for storage
- `intl` for money and dates

## Run

```bash
flutter pub get
flutter run
```

## Tests

```bash
flutter test
```
