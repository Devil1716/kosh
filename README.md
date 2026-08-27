# Kosh

Offline pocket ledger for Android, Windows, and web. Track income and spend, split it by category, and see the month at a glance. Data stays on the device.

First launch loads a demo month so you can tap through the app immediately.

## Test it

Flutter SDK is expected at `C:\Users\DaRkAngeL\flutter`.

```bash
cd C:\Users\DaRkAngeL\Desktop\kosh
C:\Users\DaRkAngeL\flutter\bin\flutter pub get
C:\Users\DaRkAngeL\flutter\bin\flutter test
C:\Users\DaRkAngeL\flutter\bin\flutter run -d chrome
```

Or on Windows desktop:

```bash
C:\Users\DaRkAngeL\flutter\bin\flutter run -d windows
```

## What to try

- Ledger: month switcher, search, swipe to delete (Undo in the snackbar)
- Add: spend/income, amount chips, categories, date
- Insights: budget remaining and category split
- Settings: theme, budget, currency, load demo month, wipe data

## Stack

- Flutter / Dart
- `ChangeNotifier` for app state
- `shared_preferences` for storage
- `intl` for money and dates
